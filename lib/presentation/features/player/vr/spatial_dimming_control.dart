import 'package:flutter/material.dart';

import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_slider.dart';

/// Sets how dark the camera feed behind the spatial scene is, from 0 up to
/// [maxDimming].
class SpatialDimmingControl extends StatelessWidget {
  const SpatialDimmingControl({
    super.key,
    required this.dimming,
    required this.maxDimming,
    required this.onChanged,
  });

  final double dimming;
  final double maxDimming;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.brightness_6_rounded,
                color: AppColors.textSecondary,
                size: 18,
              ),
              AppSpacing.hGapSm,
              Text(context.l10n.vrDimming, style: AppTextStyles.label),
              const Spacer(),
              Text(
                '${(dimming * 100).round()}%',
                style: AppTextStyles.captionStrong.copyWith(
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          AppSpacing.vGapSm,
          AppSlider(
            value: dimming / maxDimming,
            semanticLabel: context.l10n.vrDimming,
            thumbColor: AppColors.accent,
            onChanged: (value) => onChanged(value * maxDimming),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(context.l10n.vrBright, style: AppTextStyles.caption),
              Text(context.l10n.vrDark, style: AppTextStyles.caption),
            ],
          ),
        ],
      ),
    );
  }
}
