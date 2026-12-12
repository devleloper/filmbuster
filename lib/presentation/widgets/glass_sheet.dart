import 'dart:ui';

import 'package:flutter/material.dart'
    show
        AnimationStyle,
        Material,
        MaterialLocalizations,
        MaterialType,
        showModalBottomSheet;
import 'package:flutter/widgets.dart';

import '../../core/utils/device_detector.dart';
import '../../core/utils/responsive.dart';
import '../theme/app_theme.dart';

/// Presents modal content on a frosted surface: a content-sized bottom sheet on
/// compact touch and pointer layouts, or a centred dialog (up to
/// [AppSizes.dialogMaxWidth]) on medium+ widths and leanback layouts.
///
/// When [title] is provided, the modal wraps [builder] (and optional [footer])
/// in a [GlassSheet]. Transitions collapse to zero duration under reduced
/// motion.
Future<T?> showGlassModal<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  Widget? footer,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
  String? barrierLabel,
}) {
  final useDialog =
      DeviceDetector.isLeanback(context) ||
      ResponsiveLayout.of(context).breakpoint != ResponsiveBreakpoint.compact;
  final reduced = AppMotion.reduced(context);

  Widget buildContent(BuildContext modalContext) {
    final child = builder(modalContext);
    if (title == null) return child;
    return GlassSheet(title: title, footer: footer, child: child);
  }

  if (!useDialog) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparent,
      barrierColor: AppColors.scrimStrong,
      isDismissible: barrierDismissible,
      enableDrag: barrierDismissible,
      useRootNavigator: useRootNavigator,
      sheetAnimationStyle: reduced
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: AppDurations.medium,
              reverseDuration: AppDurations.fast,
            ),
      builder: (sheetContext) {
        final maxHeight =
            MediaQuery.sizeOf(sheetContext).height *
            AppSizes.modalMaxHeightFactor;
        return Padding(
          padding: MediaQuery.viewInsetsOf(sheetContext),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: _GlassModalScope(
              isDialog: false,
              hasSurface: true,
              child: GlassSheetSurface(
                borderRadius: AppRadius.sheetTop,
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    width: double.infinity,
                    child: buildContent(sheetContext),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel:
        barrierLabel ??
        MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.scrimStrong,
    useRootNavigator: useRootNavigator,
    transitionDuration: reduced ? Duration.zero : AppDurations.medium,
    pageBuilder: (dialogContext, _, _) {
      final maxHeight =
          MediaQuery.sizeOf(dialogContext).height *
          AppSizes.modalMaxHeightFactor;
      return SafeArea(
        child: Padding(
          padding:
              MediaQuery.viewInsetsOf(dialogContext) +
              const EdgeInsets.all(AppSpacing.xl),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: AppSizes.dialogMaxWidth,
                maxHeight: maxHeight,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: _GlassModalScope(
                  isDialog: true,
                  hasSurface: true,
                  child: GlassSheetSurface(
                    borderRadius: AppRadius.xlAll,
                    child: SizedBox(
                      width: double.infinity,
                      child: buildContent(dialogContext),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (animContext, animation, _, child) {
      if (AppMotion.reduced(animContext)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppCurves.standard,
        reverseCurve: AppCurves.exit,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: AppFocus.pressScale,
            end: 1,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Frosted sheet with a title above a scrollable [child] and an optional pinned
/// [footer], sized to its content up to [AppSizes.modalMaxHeightFactor].
class GlassSheet extends StatelessWidget {
  const GlassSheet({
    super.key,
    required this.title,
    required this.child,
    this.footer,
    this.borderRadius,
  });

  final String title;
  final Widget child;

  /// Optional actions pinned below [child] so they remain reachable while
  /// scrolling.
  final Widget? footer;

  /// Overrides the surface corner radii when used outside [showGlassModal].
  final BorderRadius? borderRadius;

  /// Padding for a list inside the sheet. The top inset keeps the focus ring
  /// of the first row clear of the list's clip edge.
  static const EdgeInsets listPadding = EdgeInsets.fromLTRB(
    AppSpacing.xxxl,
    AppFocus.ringExtent,
    AppSpacing.xxxl,
    AppSpacing.xl,
  );

  @override
  Widget build(BuildContext context) {
    final scope = _GlassModalScope.maybeOf(context);
    final footer = this.footer;

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xxxl,
            AppSpacing.xl,
            AppSpacing.xxxl,
            AppSpacing.md,
          ),
          child: Text(title, style: AppTextStyles.titleLarge),
        ),
        Flexible(child: child),
        if (footer != null) _SheetFooter(child: footer),
      ],
    );

    if (scope?.hasSurface ?? false) return body;

    final maxHeight =
        MediaQuery.sizeOf(context).height * AppSizes.modalMaxHeightFactor;
    final radius = borderRadius ?? AppRadius.sheetTop;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: GlassSheetSurface(
        borderRadius: radius,
        child: SafeArea(
          top: false,
          bottom: radius == AppRadius.sheetTop,
          child: body,
        ),
      ),
    );
  }
}

class _SheetFooter extends StatelessWidget {
  const _SheetFooter({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: child,
        ),
      ),
    );
  }
}

/// The frosted surface of a sheet, dialog, or status banner.
class GlassSheetSurface extends StatelessWidget {
  const GlassSheetSurface({
    super.key,
    this.padding = EdgeInsets.zero,
    this.borderRadius = AppRadius.sheetTop,
    required this.child,
  });

  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Widget child;

  static const double _blurSigma = 12;
  static const BorderSide _edge = BorderSide(
    width: 0.5,
    color: AppColors.borderStrong,
  );

  @override
  Widget build(BuildContext context) {
    final border = borderRadius == AppRadius.sheetTop
        ? const Border(top: _edge, left: _edge, right: _edge)
        : const Border.fromBorderSide(_edge);

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: AppColors.glassSheet,
            borderRadius: borderRadius,
            border: border,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GlassModalScope extends InheritedWidget {
  const _GlassModalScope({
    required this.isDialog,
    required this.hasSurface,
    required super.child,
  });

  final bool isDialog;
  final bool hasSurface;

  static _GlassModalScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GlassModalScope>();

  @override
  bool updateShouldNotify(_GlassModalScope oldWidget) =>
      oldWidget.isDialog != isDialog || oldWidget.hasSurface != hasSurface;
}
