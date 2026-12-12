import 'dart:async';

import '../../../../core/error/app_failure.dart';
import '../../../../core/mode/active_playback_registry.dart';
import '../../../../domain/models/playback_session.dart';
import '../../../../domain/repositories/cinema_repository.dart';
import '../../../theme/app_durations.dart';
import '../models/playback_status.dart';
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
  final String? _sourceId;
  final PlaybackProfile _profile;
  final Duration _notReadyRetryDelay;
  final List<SubtitleTrackInfo> _sourceSubtitles;

  PlaybackSession? _activeSession;
  Duration _sessionOffset = Duration.zero;
  Duration? _sessionDuration;
  String? selectedAudioId;
  String? _selectedExternalSubtitleId;
  bool _externalSubtitlesOff = false;

  Timer? _retryDelayTimer;
  Completer<void>? _retryDelayCompleter;
  bool _disposed = false;

  bool get isEnabled => _isServerStream && _sourceId != null && _cinema != null;

  PlaybackSession? get activeSession => _activeSession;

  bool get isHlsSession =>
      isEnabled && _activeSession?.delivery == SourceDelivery.hls;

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
    if (!isEnabled) return false;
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

  Duration effectivePosition(PlaybackStatus raw) => isHlsSession
      ? clampToMedia(_sessionOffset + raw.position, raw)
      : raw.position;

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

  /// Translates engine-local HLS timestamps into absolute media coordinates.
  PlaybackStatus mapStatus(PlaybackStatus raw) {
    if (!isHlsSession) return raw;
    return raw.copyWith(
      position: clampToMedia(_sessionOffset + raw.position, raw),
      duration: effectiveDuration(raw),
      buffer: clampToMedia(_sessionOffset + raw.buffer, raw),
    );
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
  /// transient 503 `source-not-ready` and network failures up to 3 times.
  Future<ServerSessionResult> open({
    required Duration startAt,
    int? maxBitrate,
    String? audioTrackId,
    required void Function(String message) onWaiting,
    required void Function() onClearWaiting,
  }) async {
    final cinema = _cinema;
    final sourceId = _sourceId;
    if (cinema == null || sourceId == null) {
      return const ServerSessionCancelled();
    }

    var attempts = 0;
    while (!_disposed) {
      try {
        final session = await cinema.createPlaybackSession(
          sourceId: sourceId,
          profile: _profile,
          startAt: startAt > Duration.zero
              ? startAt.inSeconds.toDouble()
              : null,
          maxBitrate: maxBitrate,
          audioTrackId: audioTrackId ?? selectedAudioId,
        );
        if (_disposed) {
          unawaited(
            cinema.deletePlaybackSession(session.id).catchError((_) {}),
          );
          return const ServerSessionCancelled();
        }
        final previous = _activeSession;
        _activeSession = session;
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
        if (_disposed) return const ServerSessionCancelled();
        final failure = error.toAppFailure(stackTrace);
        final isNotReady =
            failure.problemType == ProblemTypes.sourceNotReady ||
            failure.statusCode == 503;
        final isTransientNetwork =
            failure is NetworkFailure || failure is TimeoutFailure;

        if ((isNotReady || isTransientNetwork) &&
            attempts < _maxNotReadyRetries) {
          attempts++;
          onWaiting(
            isNotReady ? 'Getting the file ready…' : 'Waiting for the network…',
          );
          final rawDelay = failure.retryAfter ?? _notReadyRetryDelay;
          final delay = rawDelay > AppDurations.maxRetryDelay
              ? AppDurations.maxRetryDelay
              : rawDelay;
          final completed = await _waitCancellable(delay);
          if (!completed || _disposed) return const ServerSessionCancelled();
          continue;
        }
        onClearWaiting();
        return ServerSessionFailed(failure);
      }
    }
    return const ServerSessionCancelled();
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

  Future<bool> _waitCancellable(Duration delay) async {
    if (_disposed) return false;
    if (delay <= Duration.zero) return true;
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
    return !_disposed;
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
