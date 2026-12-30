import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/mode/active_playback_registry.dart';
import '../../../../core/mode/app_mode_controller.dart';
import '../../../../core/router/back_navigation.dart';
import '../../../../core/router/route_args.dart';
import '../../../../core/settings/app_settings_controller.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/app_mode.dart';
import '../../../../domain/models/playback_session.dart';
import '../../../../domain/models/player_source.dart';
import '../../../../domain/repositories/app_preferences.dart';
import '../../../../domain/repositories/cinema_repository.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/media_image.dart';
import '../bloc/player_bloc.dart';
import '../bloc/player_event.dart';
import '../bloc/player_state.dart';
import '../layouts/player_layout.dart';
import '../services/playback_engine.dart';
import '../services/player_orientations.dart';
import '../services/player_platform_native.dart'
    if (dart.library.js_interop) '../services/player_platform_web.dart';
import '../vr/services/head_tracker.dart';
import '../vr/services/vr_camera.dart';
import '../vr/vr_entrance_route.dart';
import '../vr/vr_mode_selection.dart';
import '../vr/vr_mode_selector.dart';
import '../vr/vr_player_screen.dart';
import '../widgets/hide_system_volume_indicator.dart';
import '../widgets/player_commands.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.args});

  final PlayerRouteArgs args;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with WidgetsBindingObserver
    implements PlayerCommands {
  late final PlaybackEngine _engine = getIt<PlaybackEngine>();
  late final PlayerBloc _bloc = _createBloc()..add(const PlayerStarted());

  late final StreamSubscription<bool> _fullscreenSubscription;
  StreamSubscription<bool>? _webOrientationSub;
  Timer? _orientationUnlockTimer;
  bool? _lastPhoneLandscape;
  bool _suppressedAutoFullscreen = false;
  bool _enteringVr = false;

  PlayerBloc _createBloc() {
    final modeController = getIt.isRegistered<AppModeController>()
        ? getIt<AppModeController>()
        : null;
    final cinema = getIt.isRegistered<CinemaRepository>()
        ? getIt<CinemaRepository>()
        : null;
    final playbackRegistry = getIt.isRegistered<ActivePlaybackRegistry>()
        ? getIt<ActivePlaybackRegistry>()
        : null;
    final preferences = getIt.isRegistered<AppPreferences>()
        ? getIt<AppPreferences>()
        : null;
    final supportsTranscode =
        modeController?.capabilities?.features.transcode ?? false;
    final settings = getIt.isRegistered<AppSettingsController>()
        ? getIt<AppSettingsController>()
        : null;

    return PlayerBloc(
      args: widget.args,
      engine: _engine,
      cinemaRepository: cinema,
      playbackRegistry: playbackRegistry,
      preferences: preferences,
      mode: modeController?.mode ?? AppMode.demo,
      languageCode: settings?.locale?.languageCode,
      supportsBitrateCap: supportsTranscode,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fullscreenSubscription = fullscreenChanges.listen(
      (fullscreen) => _bloc.add(PlayerFullscreenChanged(fullscreen)),
    );
    if (kIsWeb) {
      _webOrientationSub = deviceLandscapeChanges.listen((landscape) {
        if (!mounted || _enteringVr || _bloc.state.loading) return;
        if (landscape && !_bloc.state.isFullscreen) {
          unawaited(enterAutoWebFullscreen());
        } else if (!landscape && _bloc.state.isFullscreen) {
          unawaited(exitWebFullscreen());
        }
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.immersiveSticky,
          overlays: const [],
        );
      });
    }
  }

  @override
  void didChangeMetrics() {
    if (kIsWeb) return;
    final isPhone =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
    if (!isPhone || !mounted) return;
    final view = View.of(context);
    final size = view.physicalSize / view.devicePixelRatio;
    if (size.shortestSide >= ResponsiveBreakpoint.medium.minWidth) return;

    final isLandscape = size.width > size.height;
    final previous = _lastPhoneLandscape;
    _lastPhoneLandscape = isLandscape;
    if (previous == null || previous == isLandscape) return;

    if (isLandscape) {
      if (!_enteringVr &&
          !_bloc.state.loading &&
          !_bloc.state.isFullscreen &&
          !_suppressedAutoFullscreen) {
        unawaited(
          SystemChrome.setEnabledSystemUIMode(
            SystemUiMode.immersiveSticky,
            overlays: const [],
          ),
        );
        _bloc.add(const PlayerFullscreenChanged(true));
      }
    } else {
      _suppressedAutoFullscreen = false;
      if (_bloc.state.isFullscreen) {
        _bloc.add(const PlayerFullscreenChanged(false));
        unawaited(
          SystemChrome.setPreferredOrientations(
            playerOrientations(fullscreen: false),
          ),
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final backgrounded =
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
    _bloc.add(PlayerAppBackgroundChanged(backgrounded: backgrounded));
  }

  @override
  void dispose() {
    final movie = widget.args.movie;
    final playback = _bloc.state.playback;
    if (movie != null &&
        playback != null &&
        getIt.isRegistered<AppSettingsController>() &&
        playback.position >= AppDurations.resumeThreshold) {
      getIt<AppSettingsController>().recordWatchProgress(
        movie: movie,
        position: playback.position,
        duration: playback.duration,
      );
    }
    WidgetsBinding.instance.removeObserver(this);
    _orientationUnlockTimer?.cancel();
    _webOrientationSub?.cancel();
    _fullscreenSubscription.cancel();
    _bloc.close();
    if (!kIsWeb) {
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
    } else {
      // Mobile Safari can drop WebGL image textures when tearing down a video
      // PlatformView; nudge any failed posters to reload cleanly.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        MediaImage.retryFailed();
      });
    }
    super.dispose();
  }

  @override
  void back() => context.popOrGoHome();

  @override
  void retry() => _bloc.add(const PlayerRetryRequested());

  @override
  void togglePlayPause() => _bloc.add(const PlayerPlayPauseToggled());

  @override
  void seekTo(Duration target) => _bloc.add(PlayerSeekRequested(target));

  @override
  void seekBy(int seconds) => _bloc.add(PlayerRelativeSeekRequested(seconds));

  @override
  void selectQuality(PlayerSource source) =>
      _bloc.add(PlayerQualitySwitchRequested(source));

  @override
  void selectMaxBitrate(int? maxBitrate) =>
      _bloc.add(PlayerBitrateCapSelected(maxBitrate));

  @override
  void selectAudioTrack(String id) => _bloc.add(PlayerAudioTrackSelected(id));

  @override
  void selectSubtitleTrack(String? id) =>
      _bloc.add(PlayerSubtitleTrackSelected(id));

  @override
  void setFillsScreen(bool fillsScreen) =>
      _bloc.add(PlayerFillScreenChanged(fillsScreen));

  @override
  void toggleFullscreen() {
    final isPhone =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android);
    if (isPhone && _lastPhoneLandscape == true && _bloc.state.isFullscreen) {
      _suppressedAutoFullscreen = true;
      _bloc.add(const PlayerFullscreenChanged(false));
      unawaited(
        SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.portraitUp,
        ]),
      );
      _orientationUnlockTimer?.cancel();
      _orientationUnlockTimer = Timer(AppDurations.orientationUnlockDelay, () {
        if (mounted) {
          unawaited(
            SystemChrome.setPreferredOrientations(
              playerOrientations(fullscreen: false),
            ),
          );
        }
      });
      return;
    }
    _bloc.add(const PlayerFullscreenToggled());
  }

  @override
  void adjustVolume(double delta) => _bloc.add(PlayerVolumeAdjusted(delta));

  @override
  void toggleMute() => _bloc.add(const PlayerMuteToggled());

  @override
  void enterPip() => unawaited(togglePictureInPicture());

  @override
  void toggleAmbientBlur() => _bloc.add(const PlayerAmbientBlurToggled());

  @override
  void openAirPlay() => unawaited(openAirPlayPicker());

  @override
  Future<void> enterVr() async {
    if (_enteringVr) return;
    _enteringVr = true;
    final camera = VrCamera();
    try {
      final selection = await showVrModeSelector(context, camera);
      if (selection == null) return;
      // The preview's camera is needed only by the spatial scene.
      if (selection.mode != VrMode.spatial) await camera.close();
      if (mounted) await _showVrScene(selection, camera);
    } finally {
      await camera.close();
      _enteringVr = false;
    }
  }

  Future<void> _showVrScene(VrModeSelection selection, VrCamera camera) async {
    final headTracker = HeadTracker();
    final route = VrEntranceRoute(
      reduceMotion: AppMotion.reduced(context),
      builder: (_) => BlocProvider.value(
        value: _bloc,
        child: VrPlayerScreen(
          selection: selection,
          camera: camera,
          headTracker: headTracker,
          commands: this,
          videoController: () => _engine.controller,
        ),
      ),
    );
    try {
      await Navigator.of(context).push(route);
      // The scene keeps drawing the camera and the head pose through its
      // exit transition, which outlasts the pop.
      await route.completed;
    } finally {
      headTracker.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      // Keep web `<video>` element configured for AirPlay & native iOS subtitles.
      child: BlocListener<PlayerBloc, PlayerState>(
        listenWhen: (previous, current) =>
            kIsWeb &&
            (previous.loading != current.loading ||
                previous.tracks.subtitles != current.tracks.subtitles),
        listener: (context, _) {
          final subs = [
            for (final sub in widget.args.subtitles)
              if (sub.url != null && sub.format == SubtitleFormat.webvtt)
                (url: sub.url.toString(), label: sub.label, lang: sub.lang),
          ];
          configureWebVideoForApple(subs);
        },
        // The volume drag gesture shows its own indicator.
        child: HideSystemVolumeIndicator(
          child: PlayerLayout(
            commands: this,
            movie: widget.args.movie,
            sourceSizes: widget.args.sourceSizes,
            videoController: () => _engine.controller,
          ),
        ),
      ),
    );
  }
}
