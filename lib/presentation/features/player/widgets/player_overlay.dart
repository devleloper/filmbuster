import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../../../domain/models/player_source.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../models/seek_steps.dart';
import 'overlay/overlay_visibility_controller.dart';
import 'overlay/player_controls.dart';
import 'overlay/player_keyboard_controls.dart';
import 'overlay/player_overlay_data.dart';
import 'overlay/player_stage.dart';
import 'overlay/player_surface_gestures.dart';
import 'overlay/player_top_controls.dart';
import 'player_commands.dart';
import 'player_menu.dart';
import 'seek_indicator.dart';
import 'track_menu.dart';

/// Controls over the video that fade out when idle, plus the surface
/// gestures (double tap to skip, pinch to fill) and the player's keys.
class PlayerOverlay extends StatefulWidget {
  const PlayerOverlay({super.key, required this.data, required this.commands});

  final PlayerOverlayData data;
  final PlayerCommands commands;

  @override
  State<PlayerOverlay> createState() => _PlayerOverlayState();
}

class _PlayerOverlayState extends State<PlayerOverlay>
    with SingleTickerProviderStateMixin {
  late final OverlayVisibilityController _visibility;
  late final AnimationController _fade;
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _fade,
    curve: AppCurves.enter,
    reverseCurve: AppCurves.exit,
  );
  late final PlayerCommands _controlCommands = _ControlCommands(
    () => widget.commands,
    onPlayPause: _togglePlayPause,
    onSeekBy: _seekBy,
    onToggleFullscreen: _toggleFullscreen,
  );
  final FocusNode _focusNode = FocusNode();
  final FocusNode _playPauseFocusNode = FocusNode();
  final GlobalKey _panelKey = GlobalKey();
  final GlobalKey _subtitlesKey = GlobalKey();

  int? _indicatedSeconds;
  bool _isMenuOpen = false;
  bool _hoverSuppressed = false;
  Timer? _hoverSuppressTimer;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, duration: AppDurations.playerPanel)
      ..addStatusListener(_onFadeStatusChanged)
      ..forward();
    _visibility = OverlayVisibilityController()
      ..addListener(_onVisibilityChanged);
    _holdWhilePaused();
    FocusManager.instance.addEarlyKeyEventHandler(_onKeyEvent);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visibility.setHeld(
      OverlayHold.screenReader,
      held: MediaQuery.accessibleNavigationOf(context),
    );
  }

  @override
  void didUpdateWidget(PlayerOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    _holdWhilePaused();
  }

  void _holdWhilePaused() => _visibility.setHeld(
    OverlayHold.paused,
    held: !widget.data.status.playing,
  );

  @override
  void dispose() {
    _hoverSuppressTimer?.cancel();
    FocusManager.instance.removeEarlyKeyEventHandler(_onKeyEvent);
    _visibility
      ..removeListener(_onVisibilityChanged)
      ..dispose();
    _focusNode.dispose();
    _playPauseFocusNode.dispose();
    _fade.dispose();
    super.dispose();
  }

  void _onVisibilityChanged() {
    if (_visibility.visible) {
      _fade.forward();
    } else {
      _fade.reverse();
    }
    setState(() {});
  }

  // The faded-out controls give way to the bare surface only once the fade
  // ends. While paused nothing else rebuilds the overlay, and the invisible
  // centre button would take the next tap.
  void _onFadeStatusChanged(AnimationStatus status) {
    if (!status.isDismissed || !mounted) return;
    // A focused control would take focus out of the player as it goes, and
    // the keys with it.
    if (_focusNode.hasFocus) _focusNode.requestFocus();
    setState(() {});
  }

  // Any key while a control has focus, moving between the controls included,
  // counts as using them.
  KeyEventResult _onKeyEvent(KeyEvent event) {
    if (_focusNode.hasFocus && !_focusNode.hasPrimaryFocus) _visibility.show();
    return KeyEventResult.ignored;
  }

  void _togglePlayPause() {
    widget.commands.togglePlayPause();
    _visibility.show();
  }

  void _seekBy(int seconds, {bool revealControls = true}) {
    widget.commands.seekBy(seconds);
    setState(() {
      final current = _indicatedSeconds;
      if (current != null &&
          (current.sign == seconds.sign) &&
          seconds.abs() >= skipSeconds) {
        _indicatedSeconds = current + seconds;
      } else {
        _indicatedSeconds = seconds;
      }
    });
    if (revealControls) _visibility.show();
  }

  void _toggleFullscreen() {
    if (widget.data.fullscreenControlZooms) {
      _toggleZoom();
    } else {
      widget.commands.toggleFullscreen();
    }
  }

  void _toggleZoom() =>
      widget.commands.setFillsScreen(!widget.data.fillsScreen);

  void _onSeekDragChanged(bool dragging) =>
      _visibility.setHeld(OverlayHold.seeking, held: dragging);

  void _onMenuOpenChanged(bool open) {
    if (!mounted) return;
    _visibility.setHeld(OverlayHold.menu, held: open);
    setState(() => _isMenuOpen = open);
  }

  void _onSurfaceTap(Offset position) {
    if (!_visibility.visible || _isOnPanel(position)) {
      _visibility.show();
    } else {
      _hoverSuppressed = true;
      _hoverSuppressTimer?.cancel();
      _hoverSuppressTimer = Timer(
        AppDurations.hoverSuppressAfterTap,
        () => _hoverSuppressed = false,
      );
      _visibility.hide();
    }
  }

  void _onPointerHover(PointerHoverEvent event) {
    if (event.kind != PointerDeviceKind.mouse) return;
    if (event.delta.distanceSquared < 1.0) return;
    if (_hoverSuppressed) return;
    _visibility.show();
  }

  void _onSurfaceDoubleTap(Offset position) {
    final onLeftHalf = position.dx < MediaQuery.sizeOf(context).width / 2;
    _seekBy(onLeftHalf ? -skipSeconds : skipSeconds, revealControls: false);
  }

  // The panel's height depends on breakpoint, orientation, text scale and
  // safe area, so the tap zone is the laid-out panel itself.
  bool _isOnPanel(Offset globalPosition) {
    final box = _panelKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;
    return box.size.contains(box.globalToLocal(globalPosition));
  }

  void _showControlsAndFocusPlayPause() {
    _visibility.show();
    // Controls that have faded out take the focus once they are built again.
    _playPauseFocusNode.requestFocus();
  }

  Future<void> _openSubtitles() async {
    final tracks = widget.data.tracks;
    if (tracks.subtitles.isEmpty) return;
    _onMenuOpenChanged(true);
    _visibility.show();
    // The menu opens next to its button, which may have faded out.
    await WidgetsBinding.instance.endOfFrame;
    final button = _subtitlesKey.currentContext;
    if (button == null || !button.mounted) return _onMenuOpenChanged(false);
    await showPlayerMenu(
      button,
      title: button.l10n.playerSubtitlesTitle,
      child: TrackMenu.subtitles(tracks, _controlCommands),
    );
    _onMenuOpenChanged(false);
  }

  @override
  Widget build(BuildContext context) {
    final stage = PlayerStage.of(context);
    final indicator = switch (_indicatedSeconds) {
      final seconds? => Positioned.fromRect(
        rect: stage.videoFrame,
        child: SeekIndicator(
          seconds: seconds,
          onAnimationComplete: () {
            if (mounted) setState(() => _indicatedSeconds = null);
          },
        ),
      ),
      null => null,
    };
    final controlsGone = !_visibility.visible && _fade.isDismissed;

    return PlayerKeyboardControls(
      focusNode: _focusNode,
      controlsVisible: _visibility.visible,
      onPlayPause: _controlCommands.togglePlayPause,
      onBack: _controlCommands.back,
      onSeekStep: (seconds) => _seekBy(seconds, revealControls: false),
      onShowControls: _showControlsAndFocusPlayPause,
      onToggleFullscreen: _controlCommands.toggleFullscreen,
      onToggleZoom: _toggleZoom,
      onToggleMute: _controlCommands.toggleMute,
      onOpenSubtitles: _openSubtitles,
      onAdjustVolume: _controlCommands.adjustVolume,
      child: MouseRegion(
        cursor: _visibility.visible
            ? MouseCursor.defer
            : SystemMouseCursors.none,
        onHover: _onPointerHover,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PlayerSurfaceGestures(
              onTap: _onSurfaceTap,
              onDoubleTap: _onSurfaceDoubleTap,
              onPinch: _controlCommands.setFillsScreen,
              delaySingleTap: !_visibility.visible,
              child: controlsGone
                  ? Stack(fit: StackFit.expand, children: [?indicator])
                  : FadeTransition(
                      opacity: _opacity,
                      child: _controls(stage, indicator),
                    ),
            ),
            // Hidden or fading controls have no semantics left. This node has
            // no hit area, so pointer taps still reach the surface.
            if (!_visibility.visible)
              Semantics(
                container: true,
                button: true,
                label: context.l10n.playerShowControls,
                onTap: _visibility.show,
                child: const SizedBox.expand(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _controls(PlayerStage stage, Widget? indicator) {
    final data = widget.data;
    final overVideo = !stage.isPortrait || data.fillsScreen;
    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (overVideo) const _EdgeShadows(),
          ?indicator,
          PlayerControls(
            data: data,
            commands: _controlCommands,
            onSeekDragChanged: _onSeekDragChanged,
            onMenuOpenChanged: _onMenuOpenChanged,
            isMenuOpen: _isMenuOpen,
            panelKey: _panelKey,
            subtitlesKey: _subtitlesKey,
            playPauseFocusNode: _playPauseFocusNode,
          ),
          Align(
            alignment: Alignment.topCenter,
            child: PlayerTopControls(
              title: data.movieTitle,
              movie: data.movie,
              onBack: _controlCommands.back,
              onEnterVr: data.supportsVr ? _controlCommands.enterVr : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Darkens the top and bottom of the video so the controls stay readable.
class _EdgeShadows extends StatelessWidget {
  const _EdgeShadows();

  static const double _topFraction = 0.26;
  static const double _bottomFraction = 0.37;

  static final _top = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.black.withValues(alpha: 0.9), AppColors.transparent],
  );
  static final _bottom = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: const [0, 0.84, 1],
    colors: [
      AppColors.transparent,
      AppColors.black.withValues(alpha: 0.93),
      AppColors.black,
    ],
  );

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          FractionallySizedBox(
            alignment: Alignment.topCenter,
            heightFactor: _topFraction,
            child: DecoratedBox(decoration: BoxDecoration(gradient: _top)),
          ),
          FractionallySizedBox(
            alignment: Alignment.bottomCenter,
            heightFactor: _bottomFraction,
            child: DecoratedBox(decoration: BoxDecoration(gradient: _bottom)),
          ),
        ],
      ),
    );
  }
}

/// The player's commands as the controls send them: play/pause also keeps
/// the controls on screen, a skip also shows how far it went, and fullscreen
/// zooms the video where the window has no more room to take.
class _ControlCommands implements PlayerCommands {
  _ControlCommands(
    this._player, {
    required VoidCallback onPlayPause,
    required ValueChanged<int> onSeekBy,
    required VoidCallback onToggleFullscreen,
  }) : _onPlayPause = onPlayPause,
       _onSeekBy = onSeekBy,
       _onToggleFullscreen = onToggleFullscreen;

  final PlayerCommands Function() _player;
  final VoidCallback _onPlayPause;
  final ValueChanged<int> _onSeekBy;
  final VoidCallback _onToggleFullscreen;

  @override
  void togglePlayPause() => _onPlayPause();

  @override
  void seekBy(int seconds) => _onSeekBy(seconds);

  @override
  void back() => _player().back();

  @override
  void retry() => _player().retry();

  @override
  void seekTo(Duration target) => _player().seekTo(target);

  @override
  void selectQuality(PlayerSource source) => _player().selectQuality(source);

  @override
  void selectMaxBitrate(int? maxBitrate) =>
      _player().selectMaxBitrate(maxBitrate);

  @override
  void selectAudioTrack(String id) => _player().selectAudioTrack(id);

  @override
  void selectSubtitleTrack(String? id) => _player().selectSubtitleTrack(id);

  @override
  void setFillsScreen(bool fillsScreen) =>
      _player().setFillsScreen(fillsScreen);

  @override
  void toggleFullscreen() => _onToggleFullscreen();

  @override
  void adjustVolume(double delta) => _player().adjustVolume(delta);

  @override
  void toggleMute() => _player().toggleMute();

  @override
  void enterVr() => _player().enterVr();

  @override
  void enterPip() => _player().enterPip();

  @override
  void toggleAmbientBlur() => _player().toggleAmbientBlur();

  @override
  void openAirPlay() => _player().openAirPlay();
}
