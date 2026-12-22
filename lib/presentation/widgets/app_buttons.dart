import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'app_focusable.dart';
import 'feedback/app_loading_indicator.dart';
import 'glass_surface.dart';

/// Filled yellow call-to-action button.
class PrimaryButton extends _AppButton {
  const PrimaryButton({
    super.key,
    required super.child,
    super.onPressed,
    super.icon,
    super.loading,
    super.semanticLabel,
    super.focusNode,
    super.autofocus,
  });

  @override
  _ButtonColors get _colors => const _ButtonColors(
    rest: AppColors.accent,
    hover: AppColors.accentHover,
    pressed: AppColors.accentPressed,
    content: AppColors.onAccent,
  );
}

/// Quiet button for the action next to a [PrimaryButton].
class SecondaryButton extends _AppButton {
  const SecondaryButton({
    super.key,
    required super.child,
    super.onPressed,
    super.icon,
    super.loading,
    super.semanticLabel,
    super.focusNode,
    super.autofocus,
  });

  /// Frosted, for a button that lies on a film's still.
  const SecondaryButton.glass({
    super.key,
    required super.child,
    super.onPressed,
    super.icon,
    super.loading,
    super.semanticLabel,
    super.focusNode,
    super.autofocus,
  }) : super(glass: true);

  @override
  _ButtonColors get _colors => const _ButtonColors(
    rest: AppColors.surfaceRaised,
    hover: AppColors.surfaceHover,
    pressed: AppColors.surface,
    content: AppColors.textPrimary,
  );
}

class _ButtonColors {
  const _ButtonColors({
    required this.rest,
    required this.hover,
    required this.pressed,
    required this.content,
  });

  final Color rest;
  final Color hover;
  final Color pressed;
  final Color content;
}

abstract class _AppButton extends StatelessWidget {
  const _AppButton({
    super.key,
    required this.child,
    this.onPressed,
    this.icon,
    this.loading = false,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
    this.glass = false,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Shows a spinner in place of [icon] and ignores presses.
  final bool loading;

  /// Replaces the text of [child] for screen readers when it needs context.
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool glass;

  static const double _minHeight = 50;
  static const double _minWidth = 116;
  static const double _iconSize = 22;
  static const double _disabledOpacity = 0.45;

  _ButtonColors get _colors;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final quiet = !enabled;
    final contentColor = quiet ? AppColors.textPrimary : _colors.content;
    final leading = loading
        ? const AppLoadingIndicator.small()
        : icon == null
        ? null
        : Icon(icon, size: _iconSize, color: contentColor);

    return AppFocusable(
      onPressed: enabled ? onPressed : null,
      semanticLabel: semanticLabel,
      focusNode: focusNode,
      autofocus: autofocus,
      borderRadius: AppRadius.pillAll,
      builder: (context, state, child) {
        final fill = quiet
            ? AppColors.surfaceRaised
            : state.pressed
            ? _colors.pressed
            : state.hovered
            ? _colors.hover
            : _colors.rest;
        final body = AnimatedContainer(
          duration: AppMotion.fade(context, AppDurations.press),
          constraints: const BoxConstraints(
            minWidth: _minWidth,
            minHeight: _minHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxxl,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: !glass
                ? fill
                : state.pressed || state.hovered
                ? AppColors.selectedFill
                : AppColors.transparent,
            borderRadius: AppRadius.pillAll,
          ),
          child: child,
        );
        return glass
            ? GlassSurface(borderRadius: AppRadius.pillAll, child: body)
            : body;
      },
      child: Opacity(
        opacity: quiet && !loading ? _disabledOpacity : 1,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            ?leading,
            Flexible(
              child: DefaultTextStyle(
                style: AppTextStyles.action.copyWith(color: contentColor),
                textAlign: TextAlign.center,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
