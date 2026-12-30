import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../../theme/app_durations.dart';
import '../../utils/double_tap_tracker.dart';
import '../../utils/pinch_fill_tracker.dart';

/// Taps and pinches on the video surface. When [delaySingleTap] is false
/// (controls visible), single taps fire immediately so hiding feels instant.
/// When [delaySingleTap] is true (controls hidden), a single tap waits briefly
/// so a double-tap seek never flashes the controls overlay.
class PlayerSurfaceGestures extends StatefulWidget {
  const PlayerSurfaceGestures({
    super.key,
    required this.onTap,
    required this.onDoubleTap,
    required this.onPinch,
    required this.child,
    this.delaySingleTap = false,
  });

  /// Gets the global position of the tap.
  final ValueChanged<Offset> onTap;

  /// Gets the global position of the second tap.
  final ValueChanged<Offset> onDoubleTap;

  /// Gets true for a pinch that spreads to fill the screen, false for one
  /// that closes to fit the video.
  final ValueChanged<bool> onPinch;

  final bool delaySingleTap;
  final Widget child;

  @override
  State<PlayerSurfaceGestures> createState() => _PlayerSurfaceGesturesState();
}

class _PlayerSurfaceGesturesState extends State<PlayerSurfaceGestures> {
  final DoubleTapTracker _doubleTaps = DoubleTapTracker();
  final PinchFillTracker _pinch = PinchFillTracker();
  Timer? _singleTapTimer;

  void _cancelSingleTap() {
    _singleTapTimer?.cancel();
    _singleTapTimer = null;
  }

  void _onTapUp(TapUpDetails details) {
    final position = details.globalPosition;
    if (_doubleTaps.register(position, DateTime.now())) {
      _cancelSingleTap();
      widget.onDoubleTap(position);
      return;
    }
    if (widget.delaySingleTap) {
      _cancelSingleTap();
      _singleTapTimer = Timer(AppDurations.doubleTapDelay, () {
        _singleTapTimer = null;
        if (mounted) widget.onTap(position);
      });
    } else {
      widget.onTap(position);
    }
  }

  void _onScaleStart(ScaleStartDetails details) {
    _cancelSingleTap();
    _pinch.start();
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_pinch.update(details.scale) case final fillsScreen?) {
      widget.onPinch(fillsScreen);
    }
  }

  @override
  void dispose() {
    _cancelSingleTap();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapUp: _onTapUp,
      onScaleStart: _onScaleStart,
      onScaleUpdate: _onScaleUpdate,
      behavior: HitTestBehavior.opaque,
      // Taps act by screen position; a screen reader gets the labelled
      // controls instead.
      excludeFromSemantics: true,
      child: widget.child,
    );
  }
}
