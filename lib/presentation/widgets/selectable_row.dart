import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'app_focusable.dart';

/// One selectable option in a list, rendered with either a radio dot or a
/// checkbox square in front of its title.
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
    this.isCheckbox = false,
  });

  final String title;
  final String? subtitle;
  final bool isSelected;
  final VoidCallback? onTap;
  final Widget? trailing;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Shows a square checkbox instead of a radio circle and announces it as an
  /// independent checkable control.
  final bool isCheckbox;

  static const double _minHeight = 56;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final enabled = onTap != null;

    // The vertical padding sits outside the focusable area so the focus ring
    // stays inside the row and a scrolling list does not clip it.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: AppFocusable(
        onPressed: onTap,
        checked: isSelected,
        inMutuallyExclusiveGroup: !isCheckbox,
        focusNode: focusNode,
        autofocus: autofocus,
        borderRadius: AppRadius.smAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                if (isCheckbox)
                  _CheckboxIndicator(selected: isSelected, enabled: enabled)
                else
                  _RadioDot(selected: isSelected, enabled: enabled),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xxxs,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: !enabled
                              ? AppColors.textDisabled
                              : isSelected
                              ? AppColors.primaryYellow
                              : AppColors.textPrimary,
                        ),
                        maxLines: isCheckbox ? null : 2,
                        overflow: isCheckbox ? null : TextOverflow.ellipsis,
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
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected, required this.enabled});

  final bool selected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final color = !enabled
        ? AppColors.textDisabled
        : selected
        ? AppColors.primaryYellow
        : AppColors.textTertiary;
    return AnimatedScale(
      scale: selected ? 1 : 0.85,
      duration: AppMotion.of(context, AppDurations.fast),
      curve: AppCurves.standard,
      child: Container(
        width: AppSizes.iconSm,
        height: AppSizes.iconSm,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? color : null,
          border: Border.all(color: color, width: 2),
        ),
      ),
    );
  }
}

class _CheckboxIndicator extends StatelessWidget {
  const _CheckboxIndicator({required this.selected, required this.enabled});

  final bool selected;
  final bool enabled;

  static const BorderRadius _radius = BorderRadius.all(
    Radius.circular(AppSpacing.xxs),
  );

  @override
  Widget build(BuildContext context) {
    final color = !enabled
        ? AppColors.textDisabled
        : selected
        ? AppColors.primaryYellow
        : AppColors.textTertiary;
    return AnimatedContainer(
      width: AppSizes.iconSm,
      height: AppSizes.iconSm,
      duration: AppMotion.of(context, AppDurations.fast),
      curve: AppCurves.standard,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: _radius,
        color: selected ? color : null,
        border: Border.all(color: color, width: 2),
      ),
      child: selected
          ? const Icon(
              Icons.check_rounded,
              size: AppSpacing.lg,
              color: AppColors.black,
            )
          : null,
    );
  }
}
