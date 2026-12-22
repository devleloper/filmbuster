import 'package:flutter/widgets.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/feedback/app_loading_indicator.dart';
import '../../../widgets/glass_surface.dart';

/// A spinner with what the viewer is waiting for. It fades in late enough to
/// stay out of the way of a short wait.
class BufferingIndicator extends StatelessWidget {
  const BufferingIndicator({super.key, required this.label});

  final String label;

  static const Duration fadeDuration = AppDurations.slow;
  static const Curve fadeCurve = Interval(0.6, 1);

  static const double _discSize = 48;
  static const double _labelGap = 10;

  /// Room above the disc that balances the label, so the disc and not the
  /// whole stack lies in the middle of the video.
  static const double _headroom = 30;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: fadeDuration,
        curve: fadeCurve,
        builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: _headroom),
              const GlassSurface(
                tint: GlassTint.dense,
                borderRadius: AppRadius.pillAll,
                child: SizedBox.square(
                  dimension: _discSize,
                  child: Center(
                    child: ExcludeSemantics(child: AppLoadingIndicator.small()),
                  ),
                ),
              ),
              const SizedBox(height: _labelGap),
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.scrimMedium,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xxs,
                  ),
                  child: Text(
                    label,
                    style: AppTextStyles.label,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
