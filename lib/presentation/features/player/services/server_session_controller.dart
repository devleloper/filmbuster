import 'dart:async';

import '../../../../core/error/app_failure.dart';
import '../../../../core/mode/active_playback_registry.dart';
import '../../../../domain/models/playback_session.dart';
import '../../../../domain/repositories/cinema_repository.dart';
import '../../../theme/app_durations.dart';
import '../models/playback_status.dart';
import '../models/player_notice.dart';
import '../models/player_tracks.dart';

/// Outcome of requesting or renewing a server-side playback session.
sealed class ServerSessionResult {
  const ServerSessionResult();
}

final class ServerSessionOpened extends ServerSessionResult {
  const ServerSessionOpened(this.session);

  final PlaybackSession session;
}

final class ServerSessionFailed extends ServerSessionResult {
  const ServerSessionFailed(this.failure);

  final AppFailure failure;
}

final class ServerSessionCancelled extends ServerSessionResult {
  const ServerSessionCancelled();
}

/// Manages server-side playback sessions: negotiation, cancellable retries on
/// transient 503/network errors, registry cleanup, and HLS timeline mapping.
class ServerSessionController {
  ServerSessionController({
    required CinemaRepository? cinema,
    required ActivePlaybackRegistry? registry,
    required bool isServerStream,
    required String? sourceId,
    required PlaybackProfile profile,
    required Duration notReadyRetryDelay,
    List<SubtitleTrackInfo> sourceSubtitles = const [],
  }) : _cinema = cinema,
       _registry = registry,
       _isServerStream = isServerStream,
       _sourceId = sourceId,
       _profile = profile,
       _notReadyRetryDelay = notReadyRetryDelay,
       _sourceSubtitles = sourceSubtitles;

  static const int _maxNotReadyRetries = 3;

  final CinemaRepository? _cinema;
  final ActivePlaybackRegistry? _registry;
  final bool _isServerStream;
  String? _sourceId;
  final PlaybackProfile _profile;
  final Duration _notReadyRetryDelay;
  final List<SubtitleTrackInfo> _sourceSubtitles;

  PlaybackSession? _activeSession;
  Duration _sessionOffset = Duration.zero;
  Duration? _sessionDuration;
  String? selectedAudioId;
  String? _selectedExternalSubtitleId;
  bool _externalSubtitlesOff = false;

  /// What the engine reported of the session's stream when another source
  /// took its place; null while the session's own stream is open.
  PlaybackStatus? _suspendedAt;

  int _openingId = 0;
  bool _isOpening = false;
  Timer? _retryDelayTimer;
  Completer<void>? _retryDelayCompleter;
  bool _disposed = false;

  bool get isEnabled => _isServerStream && _sourceId != null && _cinema != null;

  /// Switches the target server source identifier (used during automatic
  /// source fallback or manual server source changes).
  void setSourceId(String? sourceId) {
    _sourceId = sourceId;
  }

  PlaybackSession? get activeSession => _activeSession;

  /// Address of the session's stream, or null without a session.
  String? get streamUrl => _activeSession?.primaryUrl?.toString();

  /// Whether a session has been asked for and its stream is about to replace
  /// the open one.
  bool get isOpening => _isOpening;

  bool get isSuspended => _suspendedAt != null;

  /// Whether the open stream is a server playlist with a timeline of its own.
  bool get isHlsSession =>
      isEnabled &&
      !isSuspended &&
      _activeSession?.delivery == SourceDelivery.hls;

  Duration get sessionOffset => _sessionOffset;

  List<AudioTrackInfo> get audioTracks =>
      _activeSession?.audioTracks ?? const <AudioTrackInfo>[];

  List<SubtitleTrackInfo> get externalSubtitles => [
    ...?_activeSession?.subtitles,
    ..._sourceSubtitles,
  ];

  bool isServerAudioTrack(String id) =>
      isEnabled && audioTracks.any((track) => track.id == id);

  /// Whether an engine error message indicates an expired signed stream link.
  bool isExpiredLinkError(String message) {
    if (!isEnabled || _activeSession == null || isSuspended) return false;
    final lower = message.toLowerCase();
    return lower.contains('403') ||
        lower.contains('forbidden') ||
        lower.contains('expired') ||
        lower.contains(ProblemTypes.sourceLinkExpired);
  }

  /// Merges server audio and external WebVTT subtitle tracks with those
  /// reported by the playback engine.
  PlayerTracks mergeTracks(PlayerTracks engineTracks) {
    final subtitles = <MediaTrack>[...engineTracks.subtitles];
    final seenSubIds = {for (final t in subtitles) t.id};
    for (final ext in externalSubtitles) {
      if (seenSubIds.add(ext.id)) {
        subtitles.add(
          MediaTrack(id: ext.id, title: ext.label, language: ext.lang),
        );
      }
    }

    final audio = <MediaTrack>[...engineTracks.audio];
    final seenAudioIds = {for (final t in audio) t.id};
    for (final track in audioTracks) {
      if (seenAudioIds.add(track.id)) {
        audio.add(
          MediaTrack(id: track.id, title: track.label, language: track.lang),
        );
      }
    }

    return PlayerTracks(
      audio: audio,
      subtitles: subtitles,
      audioId: selectedAudioId ?? engineTracks.audioId,
      subtitleId: _externalSubtitlesOff
          ? null
          : (_selectedExternalSubtitleId ?? engineTracks.subtitleId),
      subtitlesOff: _externalSubtitlesOff || engineTracks.subtitlesOff,
    );
  }

  SubtitleTrackInfo? findExternalSubtitle(String id) {
    for (final track in externalSubtitles) {
      if (track.id == id && track.url != null) return track;
    }
    return null;
  }

  void markSubtitlesOff() {
    _selectedExternalSubtitleId = null;
    _externalSubtitlesOff = true;
  }

  void markExternalSubtitle(String id) {
    _selectedExternalSubtitleId = id;
    _externalSubtitlesOff = false;
  }

  void clearExternalSubtitleSelection() {
    _selectedExternalSubtitleId = null;
    _externalSubtitlesOff = false;
  }

  /// Engine start position for [session]: server HLS sessions already seek via
  /// FFmpeg `-ss`, so the media element starts at 0 within the playlist.
  Duration engineStartFor(PlaybackSession session, Duration requestedStart) =>
      session.delivery == SourceDelivery.hls ? Duration.zero : requestedStart;

  Duration effectiveDuration(PlaybackStatus raw) {
    if (!isHlsSession) return raw.duration;
    final fromEngine = _sessionOffset + raw.duration;
    final known = _sessionDuration;
    if (known == null || fromEngine > known) return fromEngine;
    return known;
  }

  Duration clampToMedia(Duration target, PlaybackStatus raw) {
    if (target < Duration.zero) return Duration.zero;
    final duration = effectiveDuration(raw);
    if (duration > Duration.zero && target > duration) return duration;
    return target;
  }

  /// The engine's time for [position] of the film.
  Duration engineTimeOf(Duration position) {
    if (!isHlsSession) return position;
    final local = position - _sessionOffset;
    return local > Duration.zero ? local : Duration.zero;
  }

  /// Stops applying the session's timeline because another source opens. The
  /// session stays, so that playback can return to it with [resume].
  void suspend(PlaybackStatus raw) {
    if (_activeSession != null) _suspendedAt ??= raw;
  }

  /// Applies the session's timeline again. Returns where its stream can start:
  /// at [position], or where it was left when its playlist does not reach that
  /// far.
  Duration resume(Duration position) {
    final left = _suspendedAt;
    _suspendedAt = null;
    if (left == null ||
        !isHlsSession ||
        localHlsSeekTarget(position, left) != null) {
      return position;
    }
    return _sessionOffset + left.position;
  }

  /// Gives up a suspended session once the other source has taken over.
  void releaseSuspended() {
    final session = _activeSession;
    final cinema = _cinema;
    if (session == null || cinema == null || !isSuspended) return;
    _forgetSession();
    _releaseSession(session.id, cinema);
  }

  void _forgetSession() {
    _activeSession = null;
    _suspendedAt = null;
    _sessionOffset = Duration.zero;
    _sessionDuration = null;
    selectedAudioId = null;
    _selectedExternalSubtitleId = null;
  }

  /// Translates engine-local HLS timestamps into absolute media coordinates.
  PlaybackStatus mapStatus(PlaybackStatus raw) {
    if (!isHlsSession) return raw;
    return raw.copyWith(
      position: clampToMedia(_sessionOffset + raw.position, raw),
      duration: effectiveDuration(raw),
      buffer: clampToMedia(_sessionOffset + raw.buffer, raw),
    );
  }

  /// The engine's time for a seek to [target], or null when only a new session
  /// gets there: the playlist does not reach that far, or its stream is about
  /// to give way to a session still being opened.
  Duration? engineSeekTarget(Duration target, PlaybackStatus raw) {
    if (isOpening) return null;
    return isHlsSession ? localHlsSeekTarget(target, raw) : target;
  }

  /// Returns the engine-local seek target when [target] lies inside the active
  /// HLS playlist window, or `null` when the session must be reopened.
  Duration? localHlsSeekTarget(Duration target, PlaybackStatus raw) {
    final localTarget = target - _sessionOffset;
    final localHorizon = raw.duration > raw.buffer ? raw.duration : raw.buffer;
    if (localTarget >= Duration.zero &&
        localHorizon > Duration.zero &&
        localTarget <= localHorizon) {
      return localTarget;
    }
    return null;
  }

  /// Negotiates a fresh server playback session starting at [startAt], retrying
  /// transient 503 `source-not-ready` and network failures up to
  /// [maxNotReadyRetries] times. A later call, or [cancelOpening], takes over
  /// from one still under way.
  Future<ServerSessionResult> open({
    required Duration startAt,
    int? maxBitrate,
    String? audioTrackId,
    int maxNotReadyRetries = _maxNotReadyRetries,
    required void Function(PlayerWait wait) onWaiting,
    required void Function() onClearWaiting,
  }) async {
    final cinema = _cinema;
    final sourceId = _sourceId;
    if (cinema == null || sourceId == null) {
      return const ServerSessionCancelled();
    }

    cancelOpening();
    _isOpening = true;
    final openingId = _openingId;
    bool isCancelled() => _disposed || openingId != _openingId;

    var attempts = 0;
    while (!isCancelled()) {
      try {
        final existingId = _activeSession?.id;
        final session = cinema is SessionReplacer && existingId != null
            ? await (cinema as SessionReplacer).replacePlaybackSession(
                sourceId: sourceId,
                profile: _profile,
                replaceSessionId: existingId,
                startAt: startAt > Duration.zero
                    ? startAt.inSeconds.toDouble()
                    : null,
                maxBitrate: maxBitrate,
                audioTrackId: audioTrackId ?? selectedAudioId,
              )
            : await cinema.createPlaybackSession(
                sourceId: sourceId,
                profile: _profile,
                startAt: startAt > Duration.zero
                    ? startAt.inSeconds.toDouble()
                    : null,
                maxBitrate: maxBitrate,
                audioTrackId: audioTrackId ?? selectedAudioId,
              );
        if (isCancelled()) {
          unawaited(
            cinema.deletePlaybackSession(session.id).catchError((_) {}),
          );
          return const ServerSessionCancelled();
        }
        _isOpening = false;
        final previous = _activeSession;
        _activeSession = session;
        _suspendedAt = null;
        if (session.delivery == SourceDelivery.hls) {
          _sessionOffset = startAt;
          final knownDuration = session.duration;
          if (knownDuration != null) {
            _sessionDuration = knownDuration;
          }
        } else {
          _sessionOffset = Duration.zero;
          _sessionDuration = null;
        }
        _registry?.register(session.id, cinema.deletePlaybackSession);
        if (previous != null && previous.id != session.id) {
          _releaseSession(previous.id, cinema);
        }
        onClearWaiting();
        return ServerSessionOpened(session);
      } catch (error, stackTrace) {
        if (isCancelled()) return const ServerSessionCancelled();
        final failure = error.toAppFailure(stackTrace);
        final isNotReady =
            failure.problemType == ProblemTypes.sourceNotReady ||
            failure.statusCode == 503;
        final isTransientNetwork =
            failure is NetworkFailure || failure is TimeoutFailure;

        if ((isNotReady || isTransientNetwork) &&
            attempts < maxNotReadyRetries) {
          attempts++;
          onWaiting(isNotReady ? PlayerWait.fileReady : PlayerWait.network);
          final rawDelay = failure.retryAfter ?? _notReadyRetryDelay;
          final delay = rawDelay > AppDurations.maxRetryDelay
              ? AppDurations.maxRetryDelay
              : rawDelay;
          await _waitCancellable(delay);
          continue;
        }
        _isOpening = false;
        onClearWaiting();
        return ServerSessionFailed(failure);
      }
    }
    return const ServerSessionCancelled();
  }

  /// Drops the answer of an [open] still under way.
  void cancelOpening() {
    _openingId++;
    _isOpening = false;
    _cancelRetryWait();
  }

  /// Cancels any pending retry wait and releases the active server session.
  void dispose() {
    _disposed = true;
    _cancelRetryWait();
    final session = _activeSession;
    _activeSession = null;
    if (session != null && _cinema != null) {
      _releaseSession(session.id, _cinema);
    }
  }

  void _releaseSession(String sessionId, CinemaRepository cinema) {
    final registry = _registry;
    if (registry != null) {
      unawaited(registry.release(sessionId));
    } else {
      unawaited(cinema.deletePlaybackSession(sessionId).catchError((_) {}));
    }
  }

  Future<void> _waitCancellable(Duration delay) async {
    if (delay <= Duration.zero) return;
    final completer = Completer<void>();
    _retryDelayCompleter = completer;
    _retryDelayTimer?.cancel();
    _retryDelayTimer = Timer(delay, () {
      if (!completer.isCompleted) completer.complete();
    });
    await completer.future;
    _retryDelayTimer = null;
    if (identical(_retryDelayCompleter, completer)) {
      _retryDelayCompleter = null;
    }
  }

  void _cancelRetryWait() {
    _retryDelayTimer?.cancel();
    _retryDelayTimer = null;
    final completer = _retryDelayCompleter;
    _retryDelayCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }
}
