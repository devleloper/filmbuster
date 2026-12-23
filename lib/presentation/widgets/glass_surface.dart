import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';

/// How much of the picture behind a [GlassSurface] shows through.
enum GlassTint {
  /// Small buttons on a picture.
  clear(AppColors.glassClear),

  /// Controls with short labels.
  regular(AppColors.glass),

  /// Navigation, sheets and menus with text to read.
  dense(AppColors.glassDense);

  const GlassTint(this.color);

  final Color color;
}

/// Frosted panel over artwork: navigation, sheets and floating buttons.
///
/// The blur is clipped to the panel. High contrast swaps it for an opaque
/// fill.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.tint = GlassTint.regular,
    this.borderRadius = AppRadius.sheetAll,
    this.border = const Border.fromBorderSide(
      BorderSide(color: AppColors.glassBorder),
    ),
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final GlassTint tint;
  final BorderRadius borderRadius;
  final BoxBorder? border;
  final EdgeInsetsGeometry padding;

  static const double _blurSigma = 12.5;

  @override
  Widget build(BuildContext context) {
    final opaque = MediaQuery.highContrastOf(context);
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        color: opaque ? AppColors.glassOpaque : tint.color,
        borderRadius: borderRadius,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: borderRadius, border: border),
        position: DecorationPosition.foreground,
        child: Padding(padding: padding, child: child),
      ),
    );
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: opaque ? null : AppShadows.glass,
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: opaque
              ? panel
              : BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: _blurSigma,
                    sigmaY: _blurSigma,
                  ),
                  child: panel,
                ),
        ),
      ),
    );
  }
}
