import 'package:flutter/material.dart' show Icons, kMinInteractiveDimension;
import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'app_focusable.dart';

/// A yellow label with an optional trailing icon and a 48 dp
/// minimum target; a null [onTap] draws it as disabled text.
class TextLink extends StatelessWidget {
  const TextLink({
    super.key,
    required this.label,
    required this.onTap,
    this.semanticLabel,
    this.semanticHint,
    this.icon = Icons.open_in_new,
    this.style = AppTextStyles.meta,
  });

  final String label;
  final VoidCallback? onTap;

  /// Screen-reader label for a [label] that is ambiguous out of context.
  final String? semanticLabel;
  final String? semanticHint;

  /// `Icons.open_in_new` for links that leave the app,
  /// `Icons.chevron_right_rounded` for in-app pages, null for none.
  final IconData? icon;

  /// Its colour is overridden.
  final TextStyle style;

  static const double _iconSize = 16;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final color = enabled ? AppColors.accent : AppColors.textDisabled;
    final textStyle = style.copyWith(color: color);

    return AppFocusable(
      onPressed: onTap,
      link: true,
      semanticLabel: semanticLabel ?? label,
      semanticHint: semanticHint,
      borderRadius: AppRadius.smAll,
      pressedScale: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: kMinInteractiveDimension,
          minWidth: kMinInteractiveDimension,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xs,
            children: [
              Flexible(child: Text(label, style: textStyle)),
              if (icon != null)
                Icon(
                  icon,
                  size: _iconSize,
                  applyTextScaling: true,
                  color: color,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
