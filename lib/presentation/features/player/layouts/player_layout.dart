import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/device_detector.dart';
import '../../../../domain/models/tmdb_movie.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../bloc/player_bloc.dart';
import '../bloc/player_state.dart';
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
          PlayerBackdrop(movie: movie, videoFrame: stage.videoFrame),
        AnimatedSwitcher(
          duration: AppMotion.fade(context, AppDurations.medium),
          switchInCurve: AppCurves.enter,
          switchOutCurve: AppCurves.exit,
          child: state.loading || state.failure != null
              ? _BeforePlayback(state: state, movie: movie, commands: commands)
              : _Playback(
                  state: state,
                  movie: movie,
                  sourceSizes: sourceSizes,
                  commands: commands,
                  videoController: videoController,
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
          Positioned.fromRect(
            rect: PlayerStage.of(context).videoFrame,
            child: Center(
              child: BufferingIndicator(
                label: waiting == null
                    ? l10n.playerLoading
                    : l10n.playerWait(waiting),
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

class _Playback extends StatelessWidget {
  const _Playback({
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
  Widget build(BuildContext context) {
    final videoFrame = PlayerStage.of(context).videoFrame;
    return Stack(
      children: [
        Positioned.fromRect(
          rect: state.fillsScreen
              ? Offset.zero & MediaQuery.sizeOf(context)
              : videoFrame,
          child: PlayerVideoSurface(
            key: ValueKey(state.engineGeneration),
            controller: videoController(),
            aspectRatio: state.playback!.aspectRatio,
            fillsScreen: state.fillsScreen,
          ),
        ),
        VideoGestureControlLayer(
          child: BlocBuilder<PlayerBloc, PlayerState>(
            builder: (context, state) => PlayerOverlay(
              data: PlayerOverlayData.of(
                state,
                movie: movie,
                sourceSizes: sourceSizes,
                supportsPip: isPictureInPictureSupported(),
                supportsVr: DeviceDetector.supportsVrCinema,
                fullscreenZooms: !fullscreenEnlarges(
                  MediaQuery.sizeOf(context),
                ),
              ),
              commands: commands,
            ),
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
