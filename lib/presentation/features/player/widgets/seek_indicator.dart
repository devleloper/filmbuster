import 'dart:math' as math;

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';

/// Restores the classic radiating petal double-tap seek indicator from earlier
/// Filmbuster builds, styled strictly with design-system tokens.
class SeekIndicator extends StatefulWidget {
  const SeekIndicator({
    super.key,
    required this.seconds,
    required this.onAnimationComplete,
  });

  /// Signed skip in seconds (accumulated across consecutive double taps).
  final int seconds;
  final VoidCallback onAnimationComplete;

  @override
  State<SeekIndicator> createState() => _SeekIndicatorState();
}

class _SeekIndicatorState extends State<SeekIndicator>
    with SingleTickerProviderStateMixin {
  static const int _petalCount = 8;
  static const double _petalRadius = 54;
  static const double _offsetFromCentre = 96;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.seekIndicator,
  );
  late final Animation<double> _scale = CurvedAnimation(
    parent: _controller,
    curve: Curves.elasticOut,
  );
  late final Animation<double> _opacity = Tween<double>(begin: 1, end: 0)
      .animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0.45, 1, curve: Curves.easeOut),
        ),
      );

  @override
  void initState() {
    super.initState();
    _play();
  }

  @override
  void didUpdateWidget(SeekIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seconds != widget.seconds) {
      _play();
    }
  }

  void _play() {
    _controller.forward(from: 0).then((_) {
      if (mounted) widget.onAnimationComplete();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rewinds = widget.seconds < 0;
    final icon = rewinds ? Icons.replay_10 : Icons.forward_10;
    final reduceMotion = AppMotion.reduced(context);

    return IgnorePointer(
      child: Center(
        child: Transform.translate(
          offset: Offset(rewinds ? -_offsetFromCentre : _offsetFromCentre, 0),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final progress = reduceMotion ? 1.0 : _scale.value;
              final alpha = reduceMotion ? 1.0 : _opacity.value;
              return Opacity(
                opacity: alpha.clamp(0.0, 1.0),
                child: SizedBox(
                  width: 140,
                  height: 140,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (!reduceMotion)
                        for (var i = 0; i < _petalCount; i++)
                          Transform.translate(
                            offset: Offset(
                              math.cos(i * (2 * math.pi / _petalCount)) *
                                  _petalRadius *
                                  progress,
                              math.sin(i * (2 * math.pi / _petalCount)) *
                                  _petalRadius *
                                  progress,
                            ),
                            child: Opacity(
                              opacity: 0.36,
                              child: Icon(
                                icon,
                                color: AppColors.accent,
                                size: (18 * progress).clamp(1.0, 22.0),
                              ),
                            ),
                          ),
                      Transform.scale(
                        scale: reduceMotion ? 1.0 : (0.72 + 0.28 * progress),
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.scrimSoft,
                            boxShadow: AppShadows.overVideo,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  icon,
                                  color: AppColors.textPrimary,
                                  size: 46,
                                ),
                                const SizedBox(height: AppSpacing.xxxs),
                                DecoratedBox(
                                  decoration: const BoxDecoration(
                                    color: AppColors.scrimStrong,
                                    borderRadius: AppRadius.pillAll,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: 2,
                                    ),
                                    child: Text(
                                      context.l10n.playerSeconds(
                                        widget.seconds.abs(),
                                      ),
                                      style: AppTextStyles.captionStrong
                                          .copyWith(color: AppColors.accent),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
