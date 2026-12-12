import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';

/// Linear progress bar with a rounded pill track and yellow fill.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.height = AppSizes.progressTrack,
    this.trackColor = AppColors.scrimMedium,
    this.fillColor = AppColors.primaryYellow,
    this.semanticLabel,
    this.semanticValue,
  });

  /// Completion fraction clamped to `0.0..1.0`.
  final double value;
  final double height;
  final Color trackColor;
  final Color fillColor;
  final String? semanticLabel;

  /// Overrides the default percentage value announced to screen readers.
  final String? semanticValue;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final percent = (clamped * 100).round();

    return Semantics(
      label: semanticLabel,
      value: semanticValue ?? '$percent percent',
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: ClipRRect(
          borderRadius: AppRadius.pillAll,
          child: DecoratedBox(
            decoration: BoxDecoration(color: trackColor),
            child: AnimatedFractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: clamped,
              heightFactor: 1,
              duration: AppMotion.of(context, AppDurations.fast),
              curve: AppCurves.standard,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: AppRadius.pillAll,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
