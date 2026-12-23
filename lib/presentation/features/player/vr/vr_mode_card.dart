import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/app_focusable.dart';

/// A selectable VR environment card in the redesigned Filmbuster VR modal:
/// 16:9 live/cinematic preview, selection badge, title, and brief hint.
class VrModeCard extends StatelessWidget {
  const VrModeCard({
    super.key,
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    required this.preview,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final accent = isSelected ? AppColors.accent : AppColors.textPrimary;

    return AppFocusable(
      onPressed: onTap,
      checked: isSelected,
      semanticLabel: title,
      borderRadius: AppRadius.cardAll,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppDurations.fast),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentTint : AppColors.surface,
          borderRadius: AppRadius.cardAll,
          border: Border.all(
            color: isSelected ? AppColors.accentBorder : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: AppRadius.smAll,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    preview,
                    if (isSelected)
                      const Positioned(
                        top: AppSpacing.xs,
                        right: AppSpacing.xs,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.scrimMedium,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            AppSpacing.vGapMd,
            Row(
              children: [
                Icon(icon, size: 16, color: accent),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.captionStrong.copyWith(color: accent),
                  ),
                ),
              ],
            ),
            if (subtitle case final subtitle?) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
