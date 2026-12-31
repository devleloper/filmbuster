import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PlatformDispatcher;

import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../../core/error/app_failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/mode/active_playback_registry.dart';
import '../../../../core/router/route_args.dart';
import '../../../../domain/models/app_mode.dart';
import '../../../../domain/models/movie_fact.dart';
import '../../../../domain/models/playback_session.dart';
import '../../../../domain/models/player_source.dart';
import '../../../../domain/repositories/app_preferences.dart';
import '../../../../domain/repositories/cinema_repository.dart';
import '../../../../domain/services/demo_movie_facts.dart';
import '../../../theme/app_durations.dart';
import '../models/playback_status.dart';
import '../models/player_notice.dart';
import '../models/player_timings.dart';
import '../models/player_tracks.dart';
import '../services/adaptive_buffer_controller.dart';
import '../services/playback_engine.dart';
import '../services/playback_engine_waits.dart';
import '../services/playback_telemetry.dart';
import '../services/player_platform_native.dart'
    if (dart.library.js_interop) '../services/player_platform_web.dart';
import '../services/progress_throttle.dart';
import '../services/seek_coordinator.dart';
import '../services/server_session_controller.dart';
import '../services/source_switcher.dart';
import '../services/stall_watchdog.dart';
import '../services/watch_position_saver.dart';
import 'player_event.dart';
import 'player_state.dart';

/// Drives one playback session: opening the source (or negotiating a server
/// playback session), seeking, renewing expired signed URLs, persisting watch
/// position, recovering stalled streams, and relaying viewer commands.
class PlayerBloc extends Bloc<PlayerEvent, PlayerState> {
  PlayerBloc({
    required PlayerRouteArgs args,
    required PlaybackEngine engine,
    PlayerTimings timings = const PlayerTimings(),
    CinemaRepository? cinemaRepository,
    ActivePlaybackRegistry? playbackRegistry,
    AppPreferences? preferences,
    AppMode mode = AppMode.demo,
    String? languageCode,
    bool supportsBitrateCap = false,
    PlaybackProfile? profile,
    Duration positionSaveInterval = AppDurations.positionSaveInterval,
    Duration notReadyRetryDelay = AppDurations.streamNotReadyRetry,
  }) : _args = args,
       _engine = engine,
       _timings = timings,
       _sessions = ServerSessionController(
         cinema: cinemaRepository,
         registry: playbackRegistry,
         isServerStream: args.isServerStream,
         sourceId: args.sourceId,
         profile: profile ?? detectPlaybackProfile(),
         notReadyRetryDelay: notReadyRetryDelay,
         sourceSubtitles: args.subtitles,
       ),
       _cinemaRepository = cinemaRepository,
       _preferences = preferences,
       _mode = mode,
       _languageCode = languageCode,
       _positionSaveInterval = positionSaveInterval,
       super(
         PlayerState(
           sources: args.sources,
           movieTitle: args.movieTitle,
           supportsBitrateCap: supportsBitrateCap && args.isServerStream,
         ),
       ) {
    on<PlayerStarted>(_onStarted);
    on<PlayerRetryRequested>(_onRetryRequested);
    on<PlayerPlaybackStatusChanged>(_onPlaybackStatusChanged);
    on<PlayerTracksChanged>(_onTracksChanged);
    on<PlayerPlayPauseToggled>(_onPlayPauseToggled);
    on<PlayerAudioTrackSelected>(_onAudioTrackSelected);
    on<PlayerSubtitleTrackSelected>(_onSubtitleTrackSelected);
    on<PlayerSeekRequested>(_onSeekRequested);
    on<PlayerRelativeSeekRequested>(_onRelativeSeekRequested);
    on<PlayerSeekCommitRequested>(_onSeekCommitRequested);
    on<PlayerStallRecoveryRequested>(_onStallRecoveryRequested);
    on<PlayerQualitySwitchRequested>(_onQualitySwitchRequested);
    on<PlayerBitrateCapSelected>(_onBitrateCapSelected);
    on<PlayerFillScreenChanged>(_onFillScreenChanged);
    on<PlayerAmbientBlurToggled>(_onAmbientBlurToggled);
    on<PlayerFullscreenToggled>(_onFullscreenToggled);
    on<PlayerFullscreenChanged>(_onFullscreenChanged);
    on<PlayerVolumeAdjusted>(_onVolumeAdjusted);
    on<PlayerMuteToggled>(_onMuteToggled);
    on<PlayerSessionExpiredDetected>(_onSessionExpiredDetected);
    on<PlayerAppBackgroundChanged>(_onAppBackgroundChanged);
    on<PlayerMovieFactsLoaded>(_onMovieFactsLoaded);
  }

  static const _log = AppLogger('Player');
  static const int _maxAutoFallbacks = 3;
  static const List<String> _stickerAssets = [
    'assets/animations/cat.json',
    'assets/animations/kiwikevin.json',
    'assets/animations/pip.json',
    'assets/animations/skull.json',
    'assets/animations/wethreebears.json',
  ];
  static final math.Random _stickerRandom = math.Random();

  static String _pickStickerAsset() =>
      _stickerAssets[_stickerRandom.nextInt(_stickerAssets.length)];

  final PlayerRouteArgs _args;
  final PlaybackEngine _engine;
  final PlayerTimings _timings;
  final ServerSessionController _sessions;
  final CinemaRepository? _cinemaRepository;
  final AppPreferences? _preferences;
  final AppMode _mode;
  final String? _languageCode;
  final Duration _positionSaveInterval;

  late final SeekCoordinator _seeks = SeekCoordinator(
    seek: _engine.seek,
    reopen: (target) => _engine.open(_streamUrl, start: target),
    recreate: (target) => _engine.recreateAt(_streamUrl, target),
    awaitSettled: _engine.settlesWithin,
    awaitProgress: _engine.playsOnPastWithin,
    seekBudget: _timings.seekBudget,
    reopenBudget: _timings.reopenBudget,
    recreateBudget: _timings.recreateBudget,
  );
  late final SourceSwitcher _sourceSwitch = SourceSwitcher(
    open: _openSource,
    playsOnPast: (position) => _engine.playsOnPastWithin(
      _sessions.engineTimeOf(position),
      _timings.qualitySwitch,
    ),
    pauseAt: (position) async {
      await _answersInTime('pause', _engine.pause);
      await _answersInTime(
        'seek',
        () => _engine.seek(_sessions.engineTimeOf(position)),
      );
      _wantsPlaying = _sourceSwitch.playing;
      // The viewer may have pressed play in the meantime.
      if (_wantsPlaying) await _answersInTime('play', _engine.play);
    },
  );
  late final ProgressThrottle _progress = ProgressThrottle(
    step: _timings.progressStep,
  );
  late final StallWatchdog _stalls = StallWatchdog(
    timeout: _timings.stall,
    onStall: () {
      if (!_isGone) add(const PlayerStallRecoveryRequested());
    },
  );
  final AdaptiveBufferController _adaptiveBuffer = AdaptiveBufferController();
  final PlaybackTelemetry _telemetry = PlaybackTelemetry();
  late final WatchPositionSaver _positionSaver = WatchPositionSaver(
    preferences: _preferences,
    mode: _mode,
    movieId: _args.movieId,
    interval: _positionSaveInterval,
    readProgress: () => (
      position: _position,
      duration: state.playback?.duration ?? Duration.zero,
    ),
  );

  final List<StreamSubscription<Object?>> _engineSubscriptions = [];
  Timer? _seekCommitTimer;
  bool _hasUncommittedSkip = false;
  bool _started = false;
  bool _closing = false;
  bool _enteredFullscreen = false;
  bool _wantsPlaying = true;
  bool _renewingSession = false;
  bool _isBackgrounded = false;

  /// The last place in the film that playback got to, or that the open stream
  /// was asked to start from.
  Duration _reachedPosition = Duration.zero;

  String? _activeStreamUrl;
  PlayerTracks _engineTracks = PlayerTracks.empty;
  double _volumeBeforeMute = 100;
  int _serverSeekGeneration = 0;
  final Set<String> _failedFallbackUrls = {};

  String get _streamUrl =>
      _activeStreamUrl ?? state.currentSource?.url ?? _args.source.url;

  bool get _isGone => _closing || isClosed;

  /// Where the viewer is in the film, or is heading for. The engine does not
  /// know it while it opens a stream, or after it failed to.
  Duration get _position {
    final target = state.pendingSeekTarget;
    if (target != null) return target;
    final status = _sessions.mapStatus(_engine.status);
    return _isReached(status) ? status.position : _reachedPosition;
  }

  /// Whether playback got to the position in [status], which otherwise is only
  /// where the engine opens the stream.
  bool _isReached(PlaybackStatus status) {
    final target = state.pendingSeekTarget;
    return target == null
        ? !status.buffering &&
              _sessions.engineTimeOf(status.position) > Duration.zero
        : status.isNear(target);
  }

  Future<void> _onStarted(
    PlayerStarted event,
    Emitter<PlayerState> emit,
  ) async {
    if (_started) return;
    _started = true;

    _engine.create();
    unawaited(_engine.hardenForStreaming());
    _engineSubscriptions.addAll([
      _engine.statusChanges.listen(_onEngineStatus),
      _engine.trackChanges.listen((tracks) => add(PlayerTracksChanged(tracks))),
      _engine.errorMessages.listen(_onEngineError),
    ]);
    _positionSaver.start();
    unawaited(_loadMovieFacts());

    await _loadMedia(emit, startAt: _args.initialPosition ?? Duration.zero);
  }

  void _onMovieFactsLoaded(
    PlayerMovieFactsLoaded event,
    Emitter<PlayerState> emit,
  ) {
    emit(state.copyWith(movieFacts: event.facts));
  }

  Future<void> _loadMovieFacts() async {
    final movieId = _args.movieId ?? _args.movie?.id;
    final rawLang = _languageCode?.trim() ?? '';
    final lang = rawLang.isNotEmpty
        ? rawLang
        : PlatformDispatcher.instance.locale.languageCode;
    final demoFacts = demoMovieFactsFor(movieId, languageCode: lang);
    if (_mode == AppMode.demo) {
      if (demoFacts.isNotEmpty && !_isGone) {
        add(PlayerMovieFactsLoaded(demoFacts));
      }
      return;
    }
    final provider = _cinemaRepository;
    if (movieId == null || provider is! MovieFactsProvider) {
      if (demoFacts.isNotEmpty && !_isGone) {
        add(PlayerMovieFactsLoaded(demoFacts));
      }
      return;
    }
    final fetched = await (provider as MovieFactsProvider)
        .getMovieFacts(movieId, language: lang)
        .catchError((_) => const <MovieFact>[]);
    if (_isGone) return;
    final resolved = fetched.isNotEmpty ? fetched : demoFacts;
    if (resolved.isNotEmpty) {
      add(PlayerMovieFactsLoaded(resolved));
    }
  }

  Future<void> _onRetryRequested(
    PlayerRetryRequested event,
    Emitter<PlayerState> emit,
  ) {
    _failedFallbackUrls.clear();
    _sessions.setSourceId(_args.sourceId);
    return _loadMedia(emit, startAt: _position);
  }

  Future<void> _loadMedia(
    Emitter<PlayerState> emit, {
    required Duration startAt,
  }) async {
    _reachedPosition = startAt;
    _adaptiveBuffer.reset();
    _telemetry.markPlayPressed();
    emit(
      state.copyWith(
        loading: true,
        loadingStage: _sessions.isEnabled
            ? PlayerLoadingStage.connecting
            : PlayerLoadingStage.buffering,
        loadingProgress: _sessions.isEnabled ? 0.22 : 0.45,
        loadingAnimationAsset: _pickStickerAsset(),
        clearFailure: true,
        clearWaiting: true,
      ),
    );

    var source = _args.source;
    if (!_sessions.isEnabled && source.url.isEmpty) {
      _failLoading(const PlaybackFailure(PlaybackProblem.noSource), emit);
      return;
    }

    var fallbacksUsed = 0;
    while (true) {
      emit(state.copyWith(currentSource: source));

      String urlToPlay = source.url;
      var engineStart = startAt;
      if (_sessions.isEnabled) {
        emit(
          state.copyWith(
            loadingStage: PlayerLoadingStage.connecting,
            loadingProgress: 0.28,
          ),
        );
        final hasFallback = _nextFallbackSource(source, fallbacksUsed) != null;
        final session = await _openServerSession(
          emit,
          startAt: startAt,
          failLoadingOnError: !hasFallback,
          // Backend already waits 6-8s on source #1 and speculatively warms #2;
          // when a fallback exists, fail over immediately instead of burning
          // another 12-20s retrying an unresponsive source.
          maxNotReadyRetries: hasFallback ? 0 : 3,
        );
        if (_isGone) return;
        if (session == null) {
          final next = _nextFallbackSource(source, fallbacksUsed);
          if (next == null) return;
          _failedFallbackUrls.add(source.url);
          fallbacksUsed++;
          source = next;
          _sessions.setSourceId(_args.sourceIds[source.url]);
          _log.warn('server session failed, falling back to ${source.label}');
          continue;
        }
        final resolvedUrl = session.primaryUrl?.toString();
        if (resolvedUrl == null || resolvedUrl.isEmpty) {
          _failLoading(const PlaybackFailure(PlaybackProblem.noAddress), emit);
          return;
        }
        _telemetry.markSessionReady();
        urlToPlay = resolvedUrl;
        _activeStreamUrl = resolvedUrl;
        engineStart = _sessions.engineStartFor(session, startAt);
        emit(state.copyWith(tracks: _sessions.mergeTracks(state.tracks)));
      } else {
        _activeStreamUrl = urlToPlay;
        if (_args.subtitles.isNotEmpty) {
          emit(state.copyWith(tracks: _sessions.mergeTracks(state.tracks)));
        }
      }

      emit(
        state.copyWith(
          loadingStage: PlayerLoadingStage.buffering,
          loadingProgress: 0.78,
        ),
      );
      _openAndPlay(urlToPlay, start: engineStart);
      var silentStarts = 0;
      var started = false;
      while (true) {
        if (await _engine.startsWithin(_timings.firstFrame)) {
          started = true;
          break;
        }
        if (_isGone) return;
        if (silentStarts == _timings.maxSilentStarts) {
          break;
        }
        silentStarts++;
        _log.warn('no frames from the engine, restarting it ($silentStarts)');
        await _answersInTime(
          'recreate',
          () => _engine.recreateAt(urlToPlay, engineStart),
        );
        if (_isGone) return;
        emit(
          state.copyWith(
            loadingStage: PlayerLoadingStage.buffering,
            loadingProgress: 0.78,
          ),
        );
        _openAndPlay(urlToPlay, start: engineStart);
      }
      if (_isGone) return;
      if (started) return;

      final next = _nextFallbackSource(source, fallbacksUsed);
      if (next != null) {
        _failedFallbackUrls.add(source.url);
        fallbacksUsed++;
        source = next;
        if (_sessions.isEnabled) {
          _sessions.setSourceId(_args.sourceIds[source.url]);
        }
        _log.warn('source never started, falling back to ${source.label}');
        continue;
      }
      _failLoading(const PlaybackFailure(PlaybackProblem.neverStarted), emit);
      return;
    }
  }

  PlayerSource? _nextFallbackSource(PlayerSource current, int fallbacksUsed) {
    if (!_sessions.isEnabled || fallbacksUsed >= _maxAutoFallbacks) return null;
    for (final candidate in state.sources) {
      if (candidate.url == current.url) continue;
      if (_failedFallbackUrls.contains(candidate.url)) continue;
      if (!_args.sourceIds.containsKey(candidate.url)) continue;
      return candidate;
    }
    return null;
  }

  Future<PlaybackSession?> _openServerSession(
    Emitter<PlayerState> emit, {
    required Duration startAt,
    int? maxBitrate,
    String? audioTrackId,
    bool failLoadingOnError = true,
    int maxNotReadyRetries = 3,
  }) async {
    var waitCount = 0;
    final result = await _sessions.open(
      startAt: startAt,
      maxBitrate: maxBitrate ?? state.maxBitrate,
      audioTrackId: audioTrackId,
      maxNotReadyRetries: maxNotReadyRetries,
      onWaiting: (wait) {
        if (_isGone) return;
        waitCount++;
        final isFile = wait == PlayerWait.fileReady;
        final stepped = isFile
            ? (0.40 + waitCount * 0.08).clamp(0.40, 0.66)
            : (0.30 + waitCount * 0.06).clamp(0.30, 0.48);
        emit(
          state.copyWith(
            waiting: wait,
            loadingStage: isFile
                ? PlayerLoadingStage.preparing
                : PlayerLoadingStage.connecting,
            loadingProgress: math.max(state.loadingProgress, stepped),
          ),
        );
      },
      onClearWaiting: () {
        if (!_isGone) emit(state.copyWith(clearWaiting: true));
      },
    );
    if (_isGone) return null;
    return switch (result) {
      ServerSessionOpened(:final session) => session,
      ServerSessionFailed(:final failure) => () {
        if (failLoadingOnError) _failLoading(failure, emit);
        return null;
      }(),
      ServerSessionCancelled() => null,
    };
  }

  bool _applySessionUrl(
    PlaybackSession session,
    Duration requestedStart,
    Emitter<PlayerState> emit,
  ) {
    final nextUrl = session.primaryUrl?.toString();
    if (nextUrl == null || nextUrl.isEmpty) return false;
    _activeStreamUrl = nextUrl;
    _reachedPosition = requestedStart;
    emit(state.copyWith(tracks: _sessions.mergeTracks(state.tracks)));
    _openAndPlay(
      nextUrl,
      start: _sessions.engineStartFor(session, requestedStart),
    );
    return true;
  }

  void _failLoading(AppFailure failure, Emitter<PlayerState> emit) {
    _telemetry.markError();
    _log.error('playback failed: ${failure.message}');
    emit(state.copyWith(loading: false, failure: failure));
  }

  void _onEngineError(String message) {
    if (_isGone || _renewingSession || !_sessions.isExpiredLinkError(message)) {
      return;
    }
    add(const PlayerSessionExpiredDetected());
  }

  Future<void> _onSessionExpiredDetected(
    PlayerSessionExpiredDetected event,
    Emitter<PlayerState> emit,
  ) async {
    if (_isGone ||
        !_sessions.isEnabled ||
        _renewingSession ||
        _sourceSwitch.isBusy) {
      return;
    }
    _renewingSession = true;
    try {
      final resumeAt = _interruptSeek(emit);
      final session = await _openServerSession(emit, startAt: resumeAt);
      if (session == null || _isGone) return;
      _applySessionUrl(session, resumeAt, emit);
    } finally {
      _renewingSession = false;
    }
  }

  void _onEngineStatus(PlaybackStatus status) {
    if (_isGone) return;
    final mapped = _sessions.mapStatus(status);
    if (_isReached(mapped)) _reachedPosition = mapped.position;
    if (!_progress.admit(mapped, pendingSeekTarget: state.pendingSeekTarget)) {
      return;
    }
    add(PlayerPlaybackStatusChanged(mapped));
  }

  void _onPlaybackStatusChanged(
    PlayerPlaybackStatusChanged event,
    Emitter<PlayerState> emit,
  ) {
    final switching = _sourceSwitch.isBusy;
    final reopening = switching || state.isSeekBuffering;
    var status = event.status;
    if (switching) status = status.copyWith(playing: _sourceSwitch.playing);
    // The film keeps its length while the engine opens its stream anew.
    if (status.duration == Duration.zero) {
      status = status.copyWith(duration: state.playback?.duration);
    }
    if (!reopening) _wantsPlaying = status.playing;
    if (!_isBackgrounded) {
      _stalls.observe(status, seeking: reopening);
      _telemetry.observe(status, seeking: reopening);
      final nextProfile = _adaptiveBuffer.observe(status, seeking: reopening);
      if (nextProfile != null) _applyAdaptiveBuffer(nextProfile);
    }

    final firstFrames =
        state.loading &&
        status.hasStarted &&
        !status.buffering &&
        state.currentSource != null;
    double? nextLoadingProgress;
    if (firstFrames) {
      nextLoadingProgress = 1.0;
    } else if (state.loading && state.currentSource != null) {
      final bufferedAheadMs = (status.buffer - _reachedPosition).inMilliseconds;
      var liveProgress = state.loadingProgress;
      if (bufferedAheadMs > 0) {
        final bufFraction = (bufferedAheadMs / 3000.0).clamp(0.0, 1.0);
        liveProgress = math.max(liveProgress, 0.76 + bufFraction * 0.19);
      }
      if (status.hasStarted && status.buffering) {
        liveProgress = math.max(liveProgress, 0.90);
      }
      if (liveProgress > state.loadingProgress + 0.005) {
        nextLoadingProgress = liveProgress;
      }
    }
    if (!_isReached(status)) {
      status = status.copyWith(position: _reachedPosition);
    }
    if (firstFrames) {
      unawaited(_engine.hardenForStreaming());
      if (_wantsPlaying && !status.playing) {
        unawaited(_engine.play());
      }
      if (kIsWeb && _wantsPlaying) {
        unawaited(
          Future<void>.delayed(AppDurations.fast, () {
            if (!_isGone && _wantsPlaying && !_engine.status.playing) {
              unawaited(_engine.play());
            }
          }),
        );
      }
    }

    final target = state.pendingSeekTarget;
    // A skip still waiting for its commit has not moved playback yet, so
    // playback running close to it is no sign that it landed.
    final landed =
        target != null &&
        !_hasUncommittedSkip &&
        !reopening &&
        status.isNear(target);
    emit(
      state.copyWith(
        playback: status,
        engineGeneration: _engine.generation,
        loading: firstFrames ? false : null,
        loadingStage: firstFrames ? PlayerLoadingStage.ready : null,
        loadingProgress: nextLoadingProgress,
        clearWaiting: firstFrames || (status.playing && !status.buffering),
        clearPendingSeekTarget: landed,
      ),
    );
  }

  void _onTracksChanged(PlayerTracksChanged event, Emitter<PlayerState> emit) {
    _engineTracks = event.tracks;
    emit(state.copyWith(tracks: _sessions.mergeTracks(event.tracks)));
  }

  Future<void> _onPlayPauseToggled(
    PlayerPlayPauseToggled event,
    Emitter<PlayerState> emit,
  ) async {
    if (_sourceSwitch.isBusy) {
      _sourceSwitch.togglePlaying();
      emit(
        state.copyWith(
          playback: state.playback?.copyWith(playing: _sourceSwitch.playing),
        ),
      );
      return;
    }
    // Pause only when both the visible UI and engine agree playback is active;
    // otherwise resume on the first tap even if one side lagged behind.
    final currentlyPlaying =
        _wantsPlaying &&
        _engine.status.playing &&
        (state.playback?.playing ?? true);
    final shouldPlay = !currentlyPlaying;
    _wantsPlaying = shouldPlay;
    if (state.playback != null) {
      emit(
        state.copyWith(playback: state.playback!.copyWith(playing: shouldPlay)),
      );
    }
    await (shouldPlay
        ? _sendCommand('play', _engine.play, emit)
        : _sendCommand('pause', _engine.pause, emit));
  }

  Future<void> _onAudioTrackSelected(
    PlayerAudioTrackSelected event,
    Emitter<PlayerState> emit,
  ) async {
    if (_isGone) return;
    if (_sessions.isServerAudioTrack(event.id)) {
      final previousAudioId = _sessions.selectedAudioId;
      _sessions.selectedAudioId = event.id;
      final resumeAt = _interruptSeek(emit);
      final session = await _openServerSession(
        emit,
        startAt: resumeAt,
        audioTrackId: event.id,
        failLoadingOnError: false,
      );
      if (_isGone) return;
      if (session == null) {
        _sessions.selectedAudioId = previousAudioId;
        emit(
          state.copyWith(
            tracks: _sessions.mergeTracks(_engineTracks),
            clearPendingSeekTarget: true,
            notice: PlayerNotice.sourceStopped,
          ),
        );
        _watchForStall();
        return;
      }
      _applySessionUrl(session, resumeAt, emit);
      return;
    }
    // Switching embedded audio tracks briefly resyncs the demuxer; reset stall
    // timer so it cannot falsely trigger a rebuild mid-switch.
    _stalls.cancel();
    await _sendCommand(
      'select audio track',
      () => _engine.selectAudioTrack(event.id),
      emit,
    );
    if (!_isGone) _watchForStall();
  }

  Future<void> _onSubtitleTrackSelected(
    PlayerSubtitleTrackSelected event,
    Emitter<PlayerState> emit,
  ) async {
    if (_isGone) return;
    _stalls.cancel();
    final id = event.id;
    if (id == null) {
      _sessions.markSubtitlesOff();
      emit(state.copyWith(tracks: _sessions.mergeTracks(state.tracks)));
      await _sendCommand(
        'select subtitle track',
        () => _engine.selectSubtitleTrack(null),
        emit,
      );
      if (!_isGone) _watchForStall();
      return;
    }

    final external = _sessions.findExternalSubtitle(id);
    if (external != null) {
      _sessions.markExternalSubtitle(external.id);
      emit(state.copyWith(tracks: _sessions.mergeTracks(state.tracks)));
      await _sendCommand(
        'select external subtitle track',
        () => _engine.selectExternalSubtitleTrack(
          external.url.toString(),
          title: external.label,
          language: external.lang,
        ),
        emit,
      );
      if (!_isGone) _watchForStall();
      return;
    }

    _sessions.clearExternalSubtitleSelection();
    await _sendCommand(
      'select subtitle track',
      () => _engine.selectSubtitleTrack(id),
      emit,
    );
    if (!_isGone) _watchForStall();
  }

  void _onFillScreenChanged(
    PlayerFillScreenChanged event,
    Emitter<PlayerState> emit,
  ) {
    emit(state.copyWith(fillsScreen: event.fillsScreen));
  }

  void _onAmbientBlurToggled(
    PlayerAmbientBlurToggled event,
    Emitter<PlayerState> emit,
  ) {
    emit(state.copyWith(ambientBlurEnabled: !state.ambientBlurEnabled));
  }

  Future<void> _onFullscreenToggled(
    PlayerFullscreenToggled event,
    Emitter<PlayerState> emit,
  ) async {
    final fullscreen = !state.isFullscreen;
    _enteredFullscreen = fullscreen;
    emit(state.copyWith(isFullscreen: fullscreen));
    await _answersInTime('fullscreen', () => _engine.setFullscreen(fullscreen));
  }

  void _onFullscreenChanged(
    PlayerFullscreenChanged event,
    Emitter<PlayerState> emit,
  ) {
    if (!event.isFullscreen) _enteredFullscreen = false;
    emit(state.copyWith(isFullscreen: event.isFullscreen));
  }

  Future<void> _onVolumeAdjusted(
    PlayerVolumeAdjusted event,
    Emitter<PlayerState> emit,
  ) async {
    final next = (state.volume + event.delta).clamp(0.0, 100.0);
    if (next > 0) _volumeBeforeMute = next;
    emit(state.copyWith(volume: next, isMuted: next == 0));
    await _sendCommand('set volume', () => _engine.setVolume(next), emit);
  }

  Future<void> _onMuteToggled(
    PlayerMuteToggled event,
    Emitter<PlayerState> emit,
  ) async {
    final nextMuted = !state.isMuted;
    final nextVolume = nextMuted
        ? 0.0
        : (_volumeBeforeMute > 0 ? _volumeBeforeMute : 100.0);
    if (nextMuted && state.volume > 0) {
      _volumeBeforeMute = state.volume;
    }
    emit(state.copyWith(isMuted: nextMuted, volume: nextVolume));
    await _sendCommand('set volume', () => _engine.setVolume(nextVolume), emit);
  }

  Future<void> _onSeekRequested(
    PlayerSeekRequested event,
    Emitter<PlayerState> emit,
  ) async {
    if (_isGone) return;
    _seekCommitTimer?.cancel();
    final target = _clampToFilm(event.target);
    emit(state.copyWith(pendingSeekTarget: target));
    if (_sourceSwitch.isBusy) {
      _sourceSwitch.seekTo(target);
      return;
    }
    await _commitSeek(emit);
  }

  void _onRelativeSeekRequested(
    PlayerRelativeSeekRequested event,
    Emitter<PlayerState> emit,
  ) {
    if (_isGone) return;
    final target = _clampToFilm(_position + Duration(seconds: event.seconds));
    emit(state.copyWith(pendingSeekTarget: target));
    if (_sourceSwitch.isBusy) {
      _sourceSwitch.seekTo(target);
      return;
    }

    _hasUncommittedSkip = true;
    _seekCommitTimer?.cancel();
    _seekCommitTimer = Timer(_timings.seekCommitDelay, () {
      if (!_isGone) add(const PlayerSeekCommitRequested());
    });
  }

  Future<void> _onSeekCommitRequested(
    PlayerSeekCommitRequested event,
    Emitter<PlayerState> emit,
  ) => _commitSeek(emit);

  /// [target] kept within the film, whose length is known from the state while
  /// the engine opens a stream.
  Duration _clampToFilm(Duration target) =>
      (state.playback ?? PlaybackStatus.empty).clampToMedia(target);

  /// Gives up a seek or a stall recovery that is under way, because the stream
  /// is about to be opened anew. Returns the position it was heading for,
  /// which stays pending until playback gets there.
  Duration _interruptSeek(Emitter<PlayerState> emit) {
    final position = _position;
    _seekCommitTimer?.cancel();
    _hasUncommittedSkip = false;
    _seeks.cancel();
    _serverSeekGeneration++;
    _sessions.cancelOpening();
    _stalls.cancel();
    emit(
      state.copyWith(
        isSeekBuffering: false,
        clearWaiting: true,
        pendingSeekTarget: position,
      ),
    );
    return position;
  }

  Future<void> _commitSeek(Emitter<PlayerState> emit) async {
    _hasUncommittedSkip = false;
    final target = state.pendingSeekTarget;
    if (target == null ||
        _isGone ||
        !_engine.isCreated ||
        _sourceSwitch.isBusy) {
      return;
    }

    // A seek buffers by design; a stall timer started before it is stale.
    _stalls.cancel();
    _telemetry.markSeekStarted();
    // This seek takes over from one still waiting for its session to play.
    _serverSeekGeneration++;
    emit(state.copyWith(isSeekBuffering: true));

    final engineTarget = _sessions.engineSeekTarget(target, _engine.status);
    final outcome = engineTarget != null
        ? await _seeks.request(engineTarget)
        : await _serverSeek(target, emit);
    if (_isGone || outcome == SeekOutcome.superseded) return;

    await _finishSeek(outcome, emit);
  }

  /// Moves to [target] with a new server session that starts there.
  Future<SeekOutcome> _serverSeek(
    Duration target,
    Emitter<PlayerState> emit,
  ) async {
    final generation = ++_serverSeekGeneration;
    final session = await _openServerSession(
      emit,
      startAt: target,
      failLoadingOnError: false,
    );
    if (_isGone || generation != _serverSeekGeneration) {
      return SeekOutcome.superseded;
    }
    if (session == null) return SeekOutcome.failed;
    // The viewer may have pressed play or pause while the server answered, so
    // this is read only now. Opening the stream sets it to playing.
    final wantsPlaying = _wantsPlaying;
    if (!_applySessionUrl(session, target, emit)) return SeekOutcome.failed;
    _wantsPlaying = wantsPlaying;
    final started = await _engine.startsFromWithin(
      _sessions.engineStartFor(session, target),
      _timings.reopenBudget,
    );
    if (_isGone || generation != _serverSeekGeneration) {
      return SeekOutcome.superseded;
    }
    return started ? SeekOutcome.recovered : SeekOutcome.failed;
  }

  Future<void> _onStallRecoveryRequested(
    PlayerStallRecoveryRequested event,
    Emitter<PlayerState> emit,
  ) async {
    // A seek, switch, or backgrounded app should never trigger a rebuild.
    if (_isGone ||
        _isBackgrounded ||
        !_engine.isCreated ||
        state.isSeekBuffering ||
        _sourceSwitch.isBusy) {
      return;
    }
    _log.warn('playback stalled, rebuilding the stream');
    final nextProfile = _adaptiveBuffer.recordStall();
    if (nextProfile != null) _applyAdaptiveBuffer(nextProfile);
    await _recoverStream(emit);
  }

  Future<void> _onAppBackgroundChanged(
    PlayerAppBackgroundChanged event,
    Emitter<PlayerState> emit,
  ) async {
    if (_isGone || _isBackgrounded == event.backgrounded) return;
    _isBackgrounded = event.backgrounded;
    if (_isBackgrounded) {
      _stalls.cancel();
      await _positionSaver.save();
    } else {
      _watchForStall();
    }
  }

  Future<void> _recoverStream(Emitter<PlayerState> emit) async {
    final needsSession = _sessions.isHlsSession || _sessions.isOpening;
    final position = _interruptSeek(emit);
    emit(state.copyWith(isSeekBuffering: true, waiting: PlayerWait.network));
    final outcome = needsSession
        ? await _serverSeek(position, emit)
        : await _seeks.request(position, skipPlainSeek: true);
    if (_isGone || outcome == SeekOutcome.superseded) return;

    await _finishSeek(outcome, emit);
  }

  Future<void> _finishSeek(
    SeekOutcome outcome,
    Emitter<PlayerState> emit,
  ) async {
    final failed = outcome == SeekOutcome.failed;
    if (!failed) _telemetry.markSeekLanded();
    emit(
      state.copyWith(
        isSeekBuffering: false,
        clearWaiting: true,
        // A target that was never reached must not anchor the next skip.
        clearPendingSeekTarget: !_hasUncommittedSkip || failed,
        engineGeneration: _engine.generation,
        notice: failed ? PlayerNotice.sourceStopped : null,
      ),
    );
    _watchForStall();
    // Reopening a stream starts playback, be it only once the network is back,
    // and this seek may have taken over from one that did; a viewer who had
    // paused expects the film to stay paused.
    if (!_wantsPlaying) {
      await _sendCommand('pause', _engine.pause, emit);
    }
  }

  /// Resumes the watch after a time when statuses did not start it: a stream
  /// that stalled meanwhile may report nothing more.
  void _watchForStall() => _stalls.observe(_engine.status, seeking: false);

  Future<void> _onQualitySwitchRequested(
    PlayerQualitySwitchRequested event,
    Emitter<PlayerState> emit,
  ) async {
    if (_isGone) return;
    final source = event.source;
    final isCurrent = state.currentSource?.url == source.url;
    if (isCurrent && !_sourceSwitch.isBusy) return;

    // Switching between two server-managed streams requires negotiating a new
    // signed playback session rather than opening the unsigned raw source URL.
    final nextServerSourceId = _args.sourceIds[source.url];
    if (_sessions.isEnabled && nextServerSourceId != null && !isCurrent) {
      final previousSourceId =
          _args.sourceIds[state.currentSource?.url] ?? _args.sourceId;
      final position = _interruptSeek(emit);
      emit(state.copyWith(isSwitchingQuality: true));
      _sessions.setSourceId(nextServerSourceId);
      final session = await _openServerSession(
        emit,
        startAt: position,
        failLoadingOnError: false,
      );
      if (_isGone) return;
      if (session == null) {
        _sessions.setSourceId(previousSourceId);
        emit(
          state.copyWith(
            isSwitchingQuality: false,
            clearPendingSeekTarget: true,
            notice: PlayerNotice.previousQualityKept,
          ),
        );
        _watchForStall();
        return;
      }
      _applySessionUrl(session, position, emit);
      emit(
        state.copyWith(
          currentSource: source,
          isSwitchingQuality: false,
          clearPendingSeekTarget: true,
        ),
      );
      _watchForStall();
      return;
    }

    final position = _interruptSeek(emit);
    emit(state.copyWith(isSwitchingQuality: true));
    final outcome = await _sourceSwitch.switchTo(
      // A server session plays its source from an address of its own.
      isCurrent ? _sessions.streamUrl ?? source.url : source.url,
      workingUrl: _streamUrl,
      position: position,
      playing: _wantsPlaying,
    );
    if (_isGone || outcome == SwitchOutcome.superseded) return;

    final switched = outcome == SwitchOutcome.switched;
    final failed = outcome == SwitchOutcome.failed;
    if (switched) {
      _sessions.releaseSuspended();
    } else {
      _log.warn('quality switch to ${source.label} did not start');
    }
    final missedSeek = _sourceSwitch.missedSeek;
    emit(
      state.copyWith(
        currentSource: switched ? source : null,
        // The tracks of a released session are gone with it.
        tracks: switched ? _sessions.mergeTracks(_engineTracks) : null,
        isSwitchingQuality: false,
        clearPendingSeekTarget: !failed && missedSeek == null,
        notice: outcome == SwitchOutcome.reverted
            ? PlayerNotice.previousQualityKept
            : null,
      ),
    );
    if (failed) {
      _wantsPlaying = _sourceSwitch.playing;
      await _recoverStream(emit);
    } else if (missedSeek != null) {
      await _commitSeek(emit);
    } else {
      _watchForStall();
    }
  }

  /// Opens [url] for the quality switch and returns where it starts.
  Duration _openSource(String url, Duration position) {
    var start = position;
    if (url == _sessions.streamUrl) {
      start = _sessions.resume(position);
    } else {
      _sessions.suspend(_engine.status);
    }
    _activeStreamUrl = url;
    _openAndPlay(url, start: _sessions.engineTimeOf(start));
    return start;
  }

  Future<void> _onBitrateCapSelected(
    PlayerBitrateCapSelected event,
    Emitter<PlayerState> emit,
  ) async {
    if (_isGone ||
        !_sessions.isEnabled ||
        state.maxBitrate == event.maxBitrate) {
      return;
    }
    final previousBitrate = state.maxBitrate;
    emit(
      state.copyWith(
        maxBitrate: event.maxBitrate,
        clearMaxBitrate: event.maxBitrate == null,
        isSwitchingQuality: true,
      ),
    );

    final resumeAt = _interruptSeek(emit);
    final session = await _openServerSession(
      emit,
      startAt: resumeAt,
      maxBitrate: event.maxBitrate,
      failLoadingOnError: false,
    );
    // A later choice of the viewer goes on from here.
    if (_isGone || state.maxBitrate != event.maxBitrate) return;
    if (session != null) {
      _applySessionUrl(session, resumeAt, emit);
      emit(state.copyWith(isSwitchingQuality: _sourceSwitch.isBusy));
    } else {
      // Keep the working stream alive and restore the previous cap label.
      emit(
        state.copyWith(
          maxBitrate: previousBitrate,
          clearMaxBitrate: previousBitrate == null,
          isSwitchingQuality: _sourceSwitch.isBusy,
          clearPendingSeekTarget: true,
          notice: PlayerNotice.previousQualityKept,
        ),
      );
      _watchForStall();
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    _telemetry.logSummary();
    _stalls.cancel();
    _seekCommitTimer?.cancel();
    await _positionSaver.stopAndFlush();
    _sessions.dispose();
    await Future.wait([
      for (final subscription in _engineSubscriptions) subscription.cancel(),
    ]);
    if (_engine.isCreated) {
      if (_enteredFullscreen) unawaited(_engine.setFullscreen(false));
      unawaited(_engine.pause().catchError((Object _) {}));
      unawaited(Future<void>.delayed(_timings.disposeGrace, _engine.dispose));
    }
    return super.close();
  }

  /// Sends a command that must answer within [PlayerTimings.engineCommand];
  /// an engine that does not is rebuilt.
  Future<void> _sendCommand(
    String name,
    Future<void> Function() run,
    Emitter<PlayerState> emit,
  ) async {
    if (await _answersInTime(name, run) || _isGone) return;
    emit(state.copyWith(notice: PlayerNotice.playerStuck));
    add(const PlayerStallRecoveryRequested());
  }

  Future<bool> _answersInTime(String name, Future<void> Function() run) async {
    try {
      await run().timeout(_timings.engineCommand);
    } on TimeoutException {
      _log.warn('$name timed out');
      return false;
    } catch (error) {
      // A command that fails outright was still answered.
      _log.warn('$name failed: $error');
    }
    return true;
  }

  void _applyAdaptiveBuffer(AdaptiveBufferProfile profile) {
    final engine = _engine;
    if (engine is AdaptiveBufferConfigurable) {
      unawaited(
        (engine as AdaptiveBufferConfigurable)
            .applyBufferProfile(profile)
            .catchError((Object error) {
              _log.warn('adaptive buffer update failed: $error');
            }),
      );
    }
  }

  void _openAndPlay(String url, {Duration start = Duration.zero}) {
    _wantsPlaying = true;
    unawaited(
      _engine
          .open(url, start: start)
          .catchError((Object error) => _log.warn('open failed: $error')),
    );
  }
}
