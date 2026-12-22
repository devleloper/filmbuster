import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'app_focusable.dart';

/// One option of a single-choice list; the chosen one is tinted and carries
/// a check mark.
class SelectableRow extends StatelessWidget {
  const SelectableRow({
    super.key,
    required this.title,
    required this.isSelected,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.focusNode,
    this.autofocus = false,
  });

  final String title;
  final String? subtitle;
  final bool isSelected;
  final VoidCallback? onTap;

  /// Shown before the check mark.
  final Widget? trailing;
  final FocusNode? focusNode;
  final bool autofocus;

  static const double _minHeight = 52;

  /// Added to the row's spacing between [trailing] and the check mark.
  static const double _trailingGap = 6;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final enabled = onTap != null;
    final color = !enabled
        ? AppColors.textDisabled
        : isSelected
        ? AppColors.accent
        : AppColors.textPrimary;

    return AppFocusable(
      onPressed: onTap,
      checked: isSelected,
      inMutuallyExclusiveGroup: true,
      focusNode: focusNode,
      autofocus: autofocus,
      borderRadius: AppRadius.controlAll,
      builder: (context, state, child) => Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.accentTint
              : state.hovered || state.pressed
              ? AppColors.selectedFill
              : AppColors.optionFill,
          border: isSelected ? Border.all(color: AppColors.accentBorder) : null,
          borderRadius: AppRadius.controlAll,
        ),
        child: child,
      ),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xxxs,
              children: [
                Text(
                  title,
                  style: AppTextStyles.action.copyWith(color: color),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null && subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: AppTextStyles.caption.copyWith(
                      color: enabled
                          ? AppColors.textSecondary
                          : AppColors.textDisabled,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (trailing != null)
            Padding(
              padding: const EdgeInsets.only(right: _trailingGap),
              child: trailing,
            ),
          if (isSelected)
            const Icon(
              Icons.check,
              size: AppSizes.iconMd,
              color: AppColors.accent,
            )
          else if (trailing != null)
            // Lines the trailing widgets of all rows up.
            const SizedBox(width: AppSizes.iconMd),
        ],
      ),
    );
  }
}
