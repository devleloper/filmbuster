import 'dart:math' as math;

import 'package:flutter/material.dart' show kMinInteractiveDimension;
import 'package:flutter/widgets.dart';

import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_slider.dart';
import '../../../widgets/glass_surface.dart';
import '../models/playback_status.dart';
import '../utils/duration_format.dart';

/// While the thumb is dragged or an arrow key is held, a bubble shows the
/// time it would seek to; the seek happens on release.
class PlayerSeekBar extends StatefulWidget {
  const PlayerSeekBar({
    super.key,
    required this.status,
    required this.onSeek,
    this.pendingTarget,
    this.onSeekDragChanged,
  });

  final PlaybackStatus status;
  final ValueChanged<Duration> onSeek;

  /// A requested position that playback has not reached yet; shown instead
  /// of the current one.
  final Duration? pendingTarget;

  final ValueChanged<bool>? onSeekDragChanged;

  @override
  State<PlayerSeekBar> createState() => _PlayerSeekBarState();
}

class _PlayerSeekBarState extends State<PlayerSeekBar> {
  static const double _keyboardStep = 0.02;
  static const double _thumbRadius = 7;

  /// From the track up to the time bubble.
  static const double _bubbleGap = 22;

  double? _draggedFraction;

  Duration get _duration => widget.status.duration;

  double? _fractionOf(Duration? position) {
    final total = _duration.inMilliseconds;
    if (position == null || total <= 0) return null;
    return (position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  double get _sliderValue =>
      _draggedFraction ??
      _fractionOf(widget.pendingTarget) ??
      _fractionOf(widget.status.position) ??
      0;

  Duration _positionAt(double fraction) {
    final total = _duration.inSeconds;
    if (total <= 0) return widget.status.position;
    return Duration(seconds: (fraction * total).round().clamp(0, total));
  }

  @override
  void dispose() {
    // Turning the device replaces the bar under the finger that drags it.
    if (_draggedFraction != null) widget.onSeekDragChanged?.call(false);
    super.dispose();
  }

  void _onChangeStart(double value) {
    setState(() => _draggedFraction = value);
    widget.onSeekDragChanged?.call(true);
  }

  void _onChangeEnd(double value) {
    setState(() => _draggedFraction = null);
    widget.onSeekDragChanged?.call(false);
    widget.onSeek(_positionAt(value));
  }

  @override
  Widget build(BuildContext context) {
    final dragged = _draggedFraction;

    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        clipBehavior: Clip.none,
        children: [
          AppSlider(
            value: _sliderValue,
            secondaryValue: _fractionOf(widget.status.buffer),
            keyboardStep: _keyboardStep,
            thumbRadius: _thumbRadius,
            thumbColor: AppColors.accent,
            thumbGlow: AppColors.accentGlow,
            trackColor: AppColors.timeline,
            trackFillsWidth: true,
            semanticLabel: context.l10n.playerSeek,
            onChangeStart: _onChangeStart,
            onChanged: (value) => setState(() => _draggedFraction = value),
            onChangeEnd: _onChangeEnd,
          ),
          if (dragged != null)
            Positioned(
              left: _bubbleLeft(constraints.maxWidth, dragged),
              bottom: kMinInteractiveDimension / 2 + _bubbleGap,
              child: _TimeBubble(
                time: formatPlaybackDuration(_positionAt(dragged)),
              ),
            ),
        ],
      ),
    );
  }

  /// Centres the bubble on the thumb and keeps it within the track.
  static double _bubbleLeft(double width, double fraction) =>
      (_thumbRadius +
              (width - _thumbRadius * 2) * fraction -
              _TimeBubble.width / 2)
          .clamp(0, math.max(0, width - _TimeBubble.width));
}

class _TimeBubble extends StatelessWidget {
  const _TimeBubble({required this.time});

  static const double width = 80;

  final String time;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      tint: GlassTint.dense,
      borderRadius: AppRadius.controlAll,
      child: Container(
        width: width,
        padding: const EdgeInsets.all(AppSpacing.sm),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(time, style: AppTextStyles.time),
        ),
      ),
    );
  }
}
