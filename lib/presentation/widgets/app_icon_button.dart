import 'package:flutter/material.dart' show kMinInteractiveDimension;
import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'app_focusable.dart';
import 'glass_surface.dart';

/// Round icon-only button; [semanticLabel] names it for screen readers.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.size = kMinInteractiveDimension,
    this.iconSize = AppSizes.iconMd,
    this.iconColor,
    this.backgroundColor,
    this.focusNode,
  }) : _tint = null;

  /// On a frosted disc, for buttons that float over artwork.
  const AppIconButton.glass({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.iconSize = AppSizes.iconMd,
    this.iconColor,
    this.focusNode,
    GlassTint tint = GlassTint.clear,
  }) : size = glassSize,
       backgroundColor = null,
       _tint = tint;

  static const double glassSize = kMinInteractiveDimension;

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final double size;
  final double iconSize;
  final Color? iconColor;

  /// Fill behind the icon.
  final Color? backgroundColor;
  final FocusNode? focusNode;

  /// Null without glass.
  final GlassTint? _tint;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.all(Radius.circular(size / 2));
    final enabled = onPressed != null;
    final glyph = SizedBox.square(
      dimension: size,
      child: Icon(
        icon,
        size: iconSize,
        color: enabled
            ? (iconColor ?? AppColors.textPrimary)
            : AppColors.textDisabled,
      ),
    );

    return AppFocusable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      focusNode: focusNode,
      borderRadius: radius,
      builder: (context, state, child) {
        final highlighted = state.hovered || state.pressed;
        if (_tint case final tint?) {
          return GlassSurface(
            tint: tint,
            borderRadius: radius,
            child: ColoredBox(
              color: highlighted
                  ? AppColors.selectedFill
                  : AppColors.transparent,
              child: child,
            ),
          );
        }
        return DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color:
                backgroundColor ??
                (highlighted ? AppColors.selectedFill : AppColors.transparent),
          ),
          child: child,
        );
      },
      child: glyph,
    );
  }
}
