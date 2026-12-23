import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../theme/app_theme.dart';
import '../../../../widgets/glass_surface.dart';
import '../../utils/duration_format.dart';
import '../buffering_indicator.dart';
import '../player_commands.dart';
import '../player_seek_bar.dart';
import 'playback_time.dart';
import 'player_button.dart';
import 'player_overlay_data.dart';
import 'player_preferences.dart';
import 'player_stage.dart';
import 'player_transport.dart';
import 'seek_bar_semantics.dart';

/// The timeline, the transport and the preferences, arranged for the window.
class PlayerControls extends StatelessWidget {
  const PlayerControls({
    super.key,
    required this.data,
    required this.commands,
    required this.onSeekDragChanged,
    required this.onMenuOpenChanged,
    this.isMenuOpen = false,
    this.panelKey,
    this.subtitlesKey,
    this.playPauseFocusNode,
  });

  final PlayerOverlayData data;
  final PlayerCommands commands;
  final ValueChanged<bool> onSeekDragChanged;
  final ValueChanged<bool> onMenuOpenChanged;
  final bool isMenuOpen;

  /// Marks the area along the bottom that belongs to the controls.
  final Key? panelKey;
  final Key? subtitlesKey;
  final FocusNode? playPauseFocusNode;

  static const double _timeShare = 0.4;

  Widget get _timeline => PlayerControlOrder(
    PlayerControl.seekBar,
    child: SeekBarSemantics(
      status: data.status,
      pendingSeekTarget: data.pendingSeekTarget,
      onSeekBy: commands.seekBy,
      child: PlayerSeekBar(
        status: data.status,
        onSeek: commands.seekTo,
        pendingTarget: data.pendingSeekTarget,
        onSeekDragChanged: onSeekDragChanged,
      ),
    ),
  );

  String get _position =>
      formatPlaybackDuration(data.pendingSeekTarget ?? data.status.position);

  String get _duration => formatPlaybackDuration(data.status.duration);

  /// Next to the preferences, large text leaves them the greater part of the
  /// row.
  Widget _timeIn(Size window) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: window.width * _timeShare),
    child: PlaybackTime(position: _position, duration: _duration),
  );

  Widget _transport({bool isOverVideo = false}) => PlayerTransport(
    isOverVideo: isOverVideo,
    isPlaying: data.status.playing,
    onPlayPause: commands.togglePlayPause,
    onSeekBy: commands.seekBy,
    playPauseFocusNode: playPauseFocusNode,
  );

  Widget get _preferences => PlayerPreferences(
    data: data,
    commands: commands,
    subtitlesKey: subtitlesKey,
    onMenuOpenChanged: onMenuOpenChanged,
  );

  @override
  Widget build(BuildContext context) {
    final stage = PlayerStage.of(context);
    final window = MediaQuery.sizeOf(context);
    return switch (stage.arrangement) {
      PlayerArrangement.portrait => _PortraitControls(
        panelKey: panelKey,
        top: stage.videoFrame.bottom,
        timeline: _timeline,
        time: PlaybackTime.toEdges(position: _position, duration: _duration),
        // The menu's sheet reaches up to the transport.
        transport: _FadesAway(
          isGone: isMenuOpen,
          child: _FadesAway.whileBuffering(
            isGone: data.isBuffering,
            child: _transport(),
          ),
        ),
        preferences: _preferences,
      ),
      PlayerArrangement.landscape => Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: _FadesAway.whileBuffering(
              isGone: data.isBuffering,
              child: _transport(isOverVideo: true),
            ),
          ),
          _LandscapePanel(
            panelKey: panelKey,
            timeline: _timeline,
            time: _timeIn(window),
            preferences: _preferences,
          ),
        ],
      ),
      PlayerArrangement.wide => _WidePanel(
        panelKey: panelKey,
        timeline: _timeline,
        transport: _transport(),
        time: _timeIn(window),
        preferences: _preferences,
      ),
    };
  }
}

class _PortraitControls extends StatelessWidget {
  const _PortraitControls({
    required this.panelKey,
    required this.top,
    required this.timeline,
    required this.time,
    required this.transport,
    required this.preferences,
  });

  final Key? panelKey;
  final double top;
  final Widget timeline;
  final Widget time;
  final Widget transport;
  final Widget preferences;

  static const int _roomBelow = 92;

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        top,
        AppSpacing.xl,
        safeBottom,
      ),
      child: Column(
        key: panelKey,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(flex: 24),
          timeline,
          time,
          const Spacer(flex: 40),
          Center(child: transport),
          const Spacer(flex: 90),
          _PreferencesPill(height: 60, child: preferences),
          // The home indicator lies in this room and does not add to it.
          Spacer(flex: math.max(1, _roomBelow - safeBottom.round())),
        ],
      ),
    );
  }
}

/// The timeline over the time and the preferences, along the bottom edge.
class _LandscapePanel extends StatelessWidget {
  const _LandscapePanel({
    required this.panelKey,
    required this.timeline,
    required this.time,
    required this.preferences,
  });

  final Key? panelKey;
  final Widget timeline;
  final Widget time;
  final Widget preferences;

  static const double _height = 84;
  static const double _rowHeight = 52;

  @override
  Widget build(BuildContext context) {
    return _AlongBottom(
      panelKey: panelKey,
      inset: 56,
      height: _height,
      children: [
        Positioned(top: 0, left: 0, right: 0, child: timeline),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: _rowHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: AppSpacing.lg,
            children: [
              time,
              Flexible(
                child: _PreferencesPill(height: _rowHeight, child: preferences),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One frosted surface with the timeline on top and every other control in a
/// row below.
class _WidePanel extends StatelessWidget {
  const _WidePanel({
    required this.panelKey,
    required this.timeline,
    required this.transport,
    required this.time,
    required this.preferences,
  });

  final Key? panelKey;
  final Widget timeline;
  final Widget transport;
  final Widget time;
  final Widget preferences;

  static const double _height = 123;

  @override
  Widget build(BuildContext context) {
    return _AlongBottom(
      panelKey: panelKey,
      inset: AppSpacing.xxl,
      height: _height,
      children: [
        // Behind the controls and not around them: it would clip the time
        // bubble and the focus rings.
        const Positioned.fill(child: GlassSurface(child: SizedBox.expand())),
        Positioned(
          top: 3,
          left: AppSpacing.xxl,
          right: AppSpacing.xxl,
          child: timeline,
        ),
        Positioned(
          left: 28,
          right: 31,
          bottom: AppSpacing.md,
          height: PlayerTransport.height,
          child: Row(
            children: [
              transport,
              const SizedBox(width: AppSpacing.xxs),
              time,
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _ScrollsWhenCrowded(child: preferences),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A panel of a fixed [height] near the bottom edge, clear of system insets.
class _AlongBottom extends StatelessWidget {
  const _AlongBottom({
    required this.panelKey,
    required this.inset,
    required this.height,
    required this.children,
  });

  final Key? panelKey;
  final double inset;
  final double height;
  final List<Widget> children;

  static const double _bottom = 18;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.only(
          left: math.max(inset, padding.left),
          right: math.max(inset, padding.right),
          bottom: math.max(_bottom, padding.bottom),
        ),
        child: SizedBox(
          key: panelKey,
          height: height,
          child: Stack(clipBehavior: Clip.none, children: children),
        ),
      ),
    );
  }
}

/// The preferences on a frosted pill of their own.
class _PreferencesPill extends StatelessWidget {
  const _PreferencesPill({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(child: GlassSurface(child: SizedBox.expand())),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: _ScrollsWhenCrowded(child: child),
          ),
        ],
      ),
    );
  }
}

/// Takes [child] out of sight and out of reach of pointers, but keeps its
/// place in the layout and the focus a remote has put on it.
class _FadesAway extends StatelessWidget {
  const _FadesAway({required this.isGone, required this.child})
    : _duration = AppDurations.playerPanel,
      _curve = Curves.linear;

  /// Gives way to a [BufferingIndicator] at the moment that one appears.
  const _FadesAway.whileBuffering({required this.isGone, required this.child})
    : _duration = BufferingIndicator.fadeDuration,
      _curve = BufferingIndicator.fadeCurve;

  final bool isGone;
  final Widget child;
  final Duration _duration;
  final Curve _curve;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isGone ? 0 : 1),
      duration: isGone ? _duration : AppDurations.playerPanel,
      curve: isGone ? _curve : Curves.linear,
      builder: (context, opacity, child) => IgnorePointer(
        ignoring: opacity == 0,
        child: Opacity(opacity: opacity, child: child),
      ),
      child: child,
    );
  }
}

/// Hides controls scrolled past the ends of their row but leaves room for
/// the focus ring around the ones in view.
class _RowClipper extends CustomClipper<Rect> {
  const _RowClipper();

  @override
  Rect getClip(Size size) => (Offset.zero & size).inflate(AppSpacing.xs);

  @override
  bool shouldReclip(_RowClipper oldClipper) => false;
}

/// Keeps every control reachable when large text leaves too little room.
class _ScrollsWhenCrowded extends StatelessWidget {
  const _ScrollsWhenCrowded({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      clipper: const _RowClipper(),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        clipBehavior: Clip.none,
        child: child,
      ),
    );
  }
}
