import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart' as mk;
import 'package:media_kit_video/media_kit_video.dart';

import '../../../../core/logging/app_logger.dart';
import '../models/playback_status.dart';
import '../models/player_tracks.dart';
import 'native_property_native.dart'
    if (dart.library.js_interop) 'native_property_web.dart';
import 'playback_engine.dart';
import 'player_orientations.dart';

/// [PlaybackEngine] on media_kit's player, the only code that talks to it.
class MediaKitPlaybackEngine implements PlaybackEngine {
  MediaKitPlaybackEngine({
    @visibleForTesting mk.Player Function() createPlayer = _newPlayer,
  }) : _createPlayer = createPlayer;

  static const _log = AppLogger('PlaybackEngine');

  static const _automaticTrackId = 'auto';
  static const _noTrackId = 'no';
  static const _bufferSize = 32 * 1024 * 1024;

  static const Map<String, String> _streamingOptions = {
    'stream-lavf-o':
        'reconnect=1,reconnect_streamed=1,reconnect_on_network_error=1,'
        'reconnect_delay_max=5,rw_timeout=30000000',
    'network-timeout': '30',
    'force-seekable': 'yes',
  };

  final mk.Player Function() _createPlayer;
  final _statusController = StreamController<PlaybackStatus>.broadcast();
  final _tracksController = StreamController<PlayerTracks>.broadcast();
  final _errorController = StreamController<String>.broadcast();
  final List<StreamSubscription<Object?>> _subscriptions = [];

  late mk.Player _player;
  late VideoController _controller;
  final Set<mk.Player> _disposedPlayers = Set<mk.Player>.identity();
  int _generation = 0;
  bool _created = false;
  bool _disposed = false;
  bool _hardened = false;
  double _volume = 100;

  /// On the web the video element leaves the page while a new source has no
  /// size yet, and the browser pauses it as it goes and as it returns. Set
  /// until the new source plays.
  bool _playsOnceShown = false;
  Duration _openedAt = Duration.zero;

  /// Grows with every stream asked for, so that an earlier one still waiting
  /// to be opened gives way.
  int _openings = 0;

  PlaybackStatus _status = PlaybackStatus.empty;

  @override
  VideoController get controller => _controller;

  @override
  int get generation => _generation;

  @override
  bool get isCreated => _created;

  @override
  PlaybackStatus get status => _status;

  @override
  double get volume => _volume;

  @override
  Stream<PlaybackStatus> get statusChanges => _statusController.stream;

  @override
  Stream<PlayerTracks> get trackChanges => _tracksController.stream;

  @override
  Stream<String> get errorMessages => _errorController.stream;

  @override
  void create() {
    if (_created || _disposed) return;
    _created = true;
    _attach(_createPlayer());
  }

  @override
  Future<void> open(String url, {Duration start = Duration.zero}) async {
    if (_disposed || !_created) return;
    _openings++;
    _playsOnceShown = kIsWeb;
    _openedAt = start;
    await _player.open(mk.Media(url, start: start));
  }

  @override
  Future<void> seek(Duration target) async {
    if (_disposed || !_created) return;
    await _player.seek(target);
  }

  @override
  Future<void> play() async {
    if (_disposed || !_created) return;
    await _player.play();
  }

  @override
  Future<void> pause() async {
    _playsOnceShown = false;
    if (_disposed || !_created) return;
    await _player.pause();
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 100.0);
    if (_disposed || !_created) return;
    await _player.setVolume(_volume);
  }

  @override
  Future<void> setFullscreen(bool fullscreen) {
    final isPhone =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (isPhone) {
      return SystemChrome.setPreferredOrientations(
        playerOrientations(fullscreen: fullscreen),
      );
    }
    return fullscreen
        ? defaultEnterNativeFullscreen()
        : defaultExitNativeFullscreen();
  }

  @override
  Future<void> selectAudioTrack(String id) async {
    if (_disposed || !_created) return;
    await _player.setAudioTrack(mk.AudioTrack(id, null, null));
  }

  @override
  Future<void> selectSubtitleTrack(String? id) async {
    if (_disposed || !_created) return;
    await _player.setSubtitleTrack(
      id == null ? mk.SubtitleTrack.no() : mk.SubtitleTrack(id, null, null),
    );
  }

  @override
  Future<void> selectExternalSubtitleTrack(
    String uri, {
    String? title,
    String? language,
  }) async {
    if (_disposed || !_created) return;
    await _player.setSubtitleTrack(
      mk.SubtitleTrack.uri(uri, title: title, language: language),
    );
  }

  @override
  Future<void> hardenForStreaming() async {
    if (_disposed || !_created || _hardened) return;
    _hardened = true;
    final platform = _player.platform;
    if (platform is! mk.NativePlayer) return;

    for (final option in _streamingOptions.entries) {
      if (_disposed) return;
      try {
        await setNativeProperty(platform, option.key, option.value);
      } catch (error) {
        _log.warn('could not set ${option.key}: $error');
      }
    }

    // Verify TLS certificates in libmpv.
    if (!_disposed) {
      try {
        await setNativeProperty(platform, 'tls-verify', 'yes');
      } catch (error) {
        _log.warn('could not set native TLS options: $error');
      }
    }
  }

  @override
  Future<void> recreateAt(String url, Duration position) async {
    if (_disposed || !_created) return;
    final opening = ++_openings;
    final stale = _player;
    _detach();
    // A wedged player may never finish disposing.
    unawaited(_disposeQuietly(stale));

    _generation++;
    _hardened = false;
    _setStatus(PlaybackStatus.empty);
    if (!_tracksController.isClosed) _tracksController.add(PlayerTracks.empty);
    final fresh = _createPlayer();
    _attach(fresh);

    await hardenForStreaming();
    if (_disposed) {
      unawaited(_disposeQuietly(fresh));
      return;
    }
    if (opening != _openings) return;
    await open(url, start: position);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _detach();
    if (!_statusController.isClosed) await _statusController.close();
    if (!_tracksController.isClosed) await _tracksController.close();
    if (!_errorController.isClosed) await _errorController.close();
    if (_created) await _disposeQuietly(_player);
  }

  static mk.Player _newPlayer() => mk.Player(
    configuration: const mk.PlayerConfiguration(bufferSize: _bufferSize),
  );

  void _attach(mk.Player player) {
    _player = player;
    _controller = VideoController(player);

    final stream = player.stream;
    // The player updates its state before the event reaches a listener, so
    // every event can publish a full snapshot.
    void publishStatus(Object? _) {
      if (!_disposed) _setStatus(_statusOf(player.state));
    }

    void publishTracks(Object? _) {
      if (!_disposed && !_tracksController.isClosed) {
        _tracksController.add(_tracksOf(player));
      }
    }

    _subscriptions.addAll([
      for (final changes in <Stream<Object?>>[
        stream.position,
        stream.duration,
        stream.buffer,
        stream.playing,
        stream.buffering,
        stream.completed,
        stream.width,
        stream.height,
      ])
        changes.listen(publishStatus),
      if (kIsWeb)
        for (final changes in <Stream<Object?>>[
          stream.width,
          stream.playing,
          stream.position,
        ])
          changes.listen((_) => _keepPlayingWhileShown(player.state)),
      stream.tracks.listen(publishTracks),
      stream.track.listen(publishTracks),
      stream.error.listen((message) {
        _log.warn('engine error: $message');
        if (!_errorController.isClosed) _errorController.add(message);
      }),
    ]);
  }

  void _keepPlayingWhileShown(mk.PlayerState state) {
    if (!_playsOnceShown || (state.width ?? 0) == 0) return;
    if (state.playing && state.position > _openedAt) {
      _playsOnceShown = false;
    } else if (!state.playing) {
      unawaited(_player.play());
    }
  }

  void _detach() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }

  void _setStatus(PlaybackStatus status) {
    if (_disposed || _statusController.isClosed || status == _status) return;
    _status = status;
    _statusController.add(status);
  }

  static PlaybackStatus _statusOf(mk.PlayerState state) => PlaybackStatus(
    position: state.position,
    duration: state.duration,
    buffer: state.buffer,
    playing: state.playing,
    buffering: state.buffering,
    completed: state.completed,
    width: state.width,
    height: state.height,
  );

  static PlayerTracks _tracksOf(mk.Player player) {
    final available = player.state.tracks;
    final selected = player.state.track;
    final subtitleId = selected.subtitle.id;
    return PlayerTracks(
      audio: [
        for (final track in available.audio)
          if (!_isPseudoTrack(track.id))
            MediaTrack(
              id: track.id,
              title: track.title,
              language: track.language,
            ),
      ],
      subtitles: [
        for (final track in available.subtitle)
          if (!_isPseudoTrack(track.id))
            MediaTrack(
              id: track.id,
              title: track.title,
              language: track.language,
            ),
      ],
      audioId: _isPseudoTrack(selected.audio.id) ? null : selected.audio.id,
      subtitleId: _isPseudoTrack(subtitleId) ? null : subtitleId,
      subtitlesOff: subtitleId == _noTrackId,
    );
  }

  /// mpv lists "auto" (the engine chooses) and "no" (none) among the
  /// tracks of the media.
  static bool _isPseudoTrack(String id) =>
      id == _automaticTrackId || id == _noTrackId;

  Future<void> _disposeQuietly(mk.Player player) async {
    if (!_disposedPlayers.add(player)) return;
    try {
      await player.dispose();
    } catch (error) {
      _log.debug('dispose of a wedged player failed: $error');
    }
  }
}
