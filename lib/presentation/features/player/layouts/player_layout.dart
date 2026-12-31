import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/device_detector.dart';
import '../../../../domain/models/tmdb_movie.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../bloc/player_bloc.dart';
import '../bloc/player_state.dart';
import '../models/player_notice.dart';
import '../services/player_platform_native.dart'
    if (dart.library.js_interop) '../services/player_platform_web.dart';
import '../utils/player_text.dart';
import '../widgets/buffering_indicator.dart';
import '../widgets/overlay/player_overlay_data.dart';
import '../widgets/overlay/player_stage.dart';
import '../widgets/overlay/player_top_controls.dart';
import '../widgets/playback_error_view.dart';
import '../widgets/player_backdrop.dart';
import '../widgets/player_commands.dart';
import '../widgets/player_error_panel.dart';
import '../widgets/player_overlay.dart';
import '../widgets/player_video_surface.dart';
import '../widgets/telegram_movie_loader.dart';
import '../widgets/video_gesture_control_layer.dart';

class PlayerLayout extends StatelessWidget {
  const PlayerLayout({
    super.key,
    required this.commands,
    required this.videoController,
    this.movie,
    this.sourceSizes = const {},
  });

  final PlayerCommands commands;

  final VideoControllerSource videoController;

  /// Null when the caller knows no more than the title.
  final TmdbMovie? movie;

  /// File sizes in bytes by the URL of the source, as far as they are known.
  final Map<String, int> sourceSizes;

  @override
  Widget build(BuildContext context) {
    // Notices appear on the nearest scaffold. Without one here that is the
    // page under the player, where nobody sees them.
    return ScaffoldMessenger(
      child: Scaffold(
        backgroundColor: AppColors.black,
        resizeToAvoidBottomInset: false,
        body: _Notices(
          // Playback progress rebuilds only the controls, below.
          child: BlocBuilder<PlayerBloc, PlayerState>(
            buildWhen: (previous, current) => !current.sameSurfaceAs(previous),
            builder: _buildStage,
          ),
        ),
      ),
    );
  }

  Widget _buildStage(BuildContext context, PlayerState state) {
    final stage = PlayerStage.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (stage.isPortrait && !state.fillsScreen)
          PlayerBackdrop(
            movie: movie,
            videoFrame: stage.videoFrame,
            enabled: state.ambientBlurEnabled,
            videoController: !state.loading && state.hasVideo
                ? videoController()
                : null,
          ),
        _CinemaOpeningStage(
          state: state,
          movie: movie,
          sourceSizes: sourceSizes,
          commands: commands,
          videoController: videoController,
        ),
      ],
    );
  }
}

/// Manages the cinema opening curtain fade-out transition while keeping
/// [PlayerVideoSurface] mounted at a stable slot underneath so Web `<video>`
/// elements are never unmounted or reparented when playback begins:
/// 1. `loading: true` shows [TelegramMovieLoader] + smooth bar + fading facts.
/// 2. On transition `loading: true -> false` (with no failure):
///    - `0.00..0.45`: loader fades out cleanly at `100%`.
///    - `0.00..1.00`: dark scrim dissolves smoothly revealing the playing film.
/// When mounted directly with `loading: false` or with reduced motion enabled,
/// renders playback immediately with no curtain.
class _CinemaOpeningStage extends StatefulWidget {
  const _CinemaOpeningStage({
    required this.state,
    required this.movie,
    required this.sourceSizes,
    required this.commands,
    required this.videoController,
  });

  final PlayerState state;
  final TmdbMovie? movie;
  final Map<String, int> sourceSizes;
  final PlayerCommands commands;
  final VideoControllerSource videoController;

  @override
  State<_CinemaOpeningStage> createState() => _CinemaOpeningStageState();
}

class _CinemaOpeningStageState extends State<_CinemaOpeningStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _curtain = AnimationController(
    vsync: this,
    duration: AppDurations.curtainFade,
  );

  PlayerState? _lastLoadingState;
  bool _sawLoading = false;
  bool _inCurtain = false;

  @override
  void initState() {
    super.initState();
    _sawLoading = widget.state.loading;
    if (widget.state.loading) {
      _lastLoadingState = widget.state;
    }
    _curtain.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _inCurtain = false;
          _lastLoadingState = null;
        });
      }
    });
  }

  @override
  void didUpdateWidget(_CinemaOpeningStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.loading) {
      _sawLoading = true;
      _lastLoadingState = widget.state;
      if (_inCurtain || _curtain.isAnimating) {
        _curtain.stop();
        _curtain.value = 0;
        _inCurtain = false;
      }
      return;
    }
    if (oldWidget.state.loading &&
        !widget.state.loading &&
        widget.state.failure == null &&
        _sawLoading &&
        !AppMotion.reduced(context)) {
      _lastLoadingState = oldWidget.state.copyWith(
        loadingStage: PlayerLoadingStage.ready,
        loadingProgress: 1.0,
        clearWaiting: true,
      );
      _inCurtain = true;
      _curtain.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _curtain.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final videoFrame = PlayerStage.of(context).videoFrame;
    final closingLoader = _lastLoadingState;
    final showVideoSurface =
        (state.currentSource != null || state.hasVideo) &&
        state.failure == null;
    final showOverlay = !state.loading && state.failure == null;
    final showBeforePlayback = state.loading || state.failure != null;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (showVideoSurface)
          Positioned.fromRect(
            key: ValueKey('video-surface-${state.engineGeneration}'),
            rect: state.fillsScreen
                ? Offset.zero & MediaQuery.sizeOf(context)
                : videoFrame,
            child: PlayerVideoSurface(
              key: ValueKey(state.engineGeneration),
              controller: widget.videoController(),
              aspectRatio: state.playback?.aspectRatio,
              fillsScreen: state.fillsScreen,
            ),
          ),
        if (showOverlay)
          _PlaybackOverlay(
            state: state,
            movie: widget.movie,
            sourceSizes: widget.sourceSizes,
            commands: widget.commands,
            videoFrame: videoFrame,
          ),
        if (showBeforePlayback)
          _BeforePlayback(
            state: state,
            movie: widget.movie,
            commands: widget.commands,
          )
        else if (_inCurtain)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _curtain,
              builder: (context, _) {
                final t = _curtain.value;
                final double blackOpacity =
                    0.88 * (1.0 - Curves.easeOutCubic.transform(t));
                final double loaderOpacity = t < 0.45
                    ? 1.0 - Curves.easeOut.transform(t / 0.45)
                    : 0.0;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: AppColors.black.withValues(
                        alpha: blackOpacity.clamp(0.0, 1.0),
                      ),
                      child: const SizedBox.expand(),
                    ),
                    if (t < 0.45 && closingLoader != null)
                      Opacity(
                        opacity: loaderOpacity.clamp(0.0, 1.0),
                        child: _BeforePlayback(
                          state: closingLoader,
                          movie: widget.movie,
                          commands: widget.commands,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }
}

/// Shows the player's notices over [child].
class _Notices extends StatelessWidget {
  const _Notices({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<PlayerBloc, PlayerState>(
      listenWhen: (previous, current) =>
          current.notice != null && current.noticeId != previous.noticeId,
      listener: (context, state) => showPlayerError(
        context,
        context.l10n.playerNotice(
          state.notice!,
          quality: state.currentSource?.label ?? '',
        ),
        bottomInset: PlayerStage.of(context).noticeInset,
      ),
      child: child,
    );
  }
}

/// The film is loading or could not be loaded.
class _BeforePlayback extends StatelessWidget {
  const _BeforePlayback({
    required this.state,
    required this.movie,
    required this.commands,
  });

  final PlayerState state;
  final TmdbMovie? movie;
  final PlayerCommands commands;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final failure = state.failure;
    final waiting = state.waiting;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (failure != null)
          ColoredBox(
            color: AppColors.scrimStrong,
            child: PlaybackErrorView(
              reason: l10n.failure(failure),
              onRetry: commands.retry,
            ),
          )
        else
          Positioned.fill(
            child: ColoredBox(
              color: AppColors.black.withValues(alpha: 0.88),
              child: TelegramMovieLoader(
                animationAsset: state.loadingAnimationAsset,
                stage: state.loadingStage,
                progress: state.loadingProgress,
                waiting: waiting,
                facts: state.movieFacts,
              ),
            ),
          ),
        Align(
          alignment: Alignment.topCenter,
          child: PlayerTopControls(
            title: state.movieTitle,
            movie: movie,
            onBack: commands.back,
          ),
        ),
      ],
    );
  }
}

class _PlaybackOverlay extends StatelessWidget {
  const _PlaybackOverlay({
    required this.state,
    required this.movie,
    required this.sourceSizes,
    required this.commands,
    required this.videoFrame,
  });

  final PlayerState state;
  final TmdbMovie? movie;
  final Map<String, int> sourceSizes;
  final PlayerCommands commands;
  final Rect videoFrame;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        VideoGestureControlLayer(
          child: BlocBuilder<PlayerBloc, PlayerState>(
            builder: (context, state) {
              final stage = PlayerStage.of(context);
              return PlayerOverlay(
                data: PlayerOverlayData.of(
                  state,
                  movie: movie,
                  sourceSizes: sourceSizes,
                  supportsPip: isPictureInPictureSupported(),
                  supportsVr: DeviceDetector.supportsVrCinema,
                  supportsAirPlay: isAirPlaySupported(),
                  showAmbientBlurToggle: stage.isPortrait && !state.fillsScreen,
                  fullscreenZooms: !fullscreenEnlarges(
                    MediaQuery.sizeOf(context),
                  ),
                ),
                commands: commands,
              );
            },
          ),
        ),
        if (state.isBuffering)
          Positioned.fromRect(
            rect: videoFrame,
            child: Center(
              child: BufferingIndicator(
                label: context.l10n.playerWait(state.waiting),
              ),
            ),
          ),
      ],
    );
  }
}
