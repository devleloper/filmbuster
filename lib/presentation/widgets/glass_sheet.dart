import 'package:flutter/material.dart'
    show
        AnimationStyle,
        Icons,
        Material,
        MaterialLocalizations,
        MaterialType,
        showModalBottomSheet;
import 'package:flutter/widgets.dart';

import '../../core/utils/device_detector.dart';
import '../../core/utils/responsive.dart';
import '../../l10n/l10n.dart';
import '../theme/app_theme.dart';
import 'app_icon_button.dart';
import 'glass_surface.dart';

/// Presents modal content on a frosted surface: a bottom sheet on phones, a
/// centred dialog on wider windows and in leanback.
///
/// When [title] is provided, the modal wraps [builder] (and optional [footer])
/// in a [GlassSheet].
Future<T?> showGlassModal<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  Widget? footer,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
  String? barrierLabel,
  double maxWidth = AppSizes.dialogMaxWidth,
  Color barrierColor = AppColors.scrimModal,
}) {
  final useDialog =
      DeviceDetector.isLeanback(context) ||
      !ResponsiveLayout.of(context).isCompact;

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
      barrierColor: barrierColor,
      isDismissible: barrierDismissible,
      enableDrag: barrierDismissible,
      useRootNavigator: useRootNavigator,
      sheetAnimationStyle: AnimationStyle(
        duration: AppMotion.fade(context, AppDurations.sheetEnter),
        reverseDuration: AppMotion.fade(context, AppDurations.sheetExit),
        curve: AppCurves.enter,
        reverseCurve: AppCurves.exit,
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
              child: GlassSurface(
                tint: GlassTint.dense,
                borderRadius: AppRadius.sheetTop,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.only(bottom: 10),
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
    barrierColor: barrierColor,
    useRootNavigator: useRootNavigator,
    transitionDuration: AppMotion.fade(context, AppDurations.dialogEnter),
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
                maxWidth: maxWidth,
                maxHeight: maxHeight,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: _GlassModalScope(
                  isDialog: true,
                  child: GlassSurface(
                    tint: GlassTint.dense,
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
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppCurves.enter,
        reverseCurve: AppCurves.exit,
      );
      final faded = FadeTransition(opacity: curved, child: child);
      if (AppMotion.reduced(animContext)) return faded;
      return ScaleTransition(
        scale: Tween<double>(
          begin: AppFocus.pressScale,
          end: 1,
        ).animate(curved),
        child: faded,
      );
    },
  );
}

/// A title and a close button above a scrollable [child] and an optional
/// pinned [footer], sized to its content.
///
/// [showGlassModal] puts it on a frosted surface; elsewhere it draws its own.
class GlassSheet extends StatelessWidget {
  const GlassSheet({
    super.key,
    required this.title,
    required this.child,
    this.footer,
    this.onClose,
    this.dense = false,
  });

  final String title;
  final Widget child;

  /// Optional actions pinned below [child] so they remain reachable while
  /// scrolling.
  final Widget? footer;

  /// Defaults to popping the route that shows the sheet.
  final VoidCallback? onClose;

  /// Tightens the header for a short menu.
  final bool dense;

  static const double horizontalPadding = AppSpacing.xxl;

  /// Padding for a list inside the sheet. The top inset keeps the focus ring
  /// of the first row clear of the list's clip edge.
  static const EdgeInsets listPadding = EdgeInsets.fromLTRB(
    horizontalPadding,
    AppFocus.ringExtent,
    horizontalPadding,
    AppSpacing.lg,
  );

  @override
  Widget build(BuildContext context) {
    final scope = _GlassModalScope.maybeOf(context);
    final footer = this.footer;

    final body = Stack(
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: dense
                  ? const EdgeInsets.fromLTRB(AppSpacing.xl, 10, 8, 0)
                  : const EdgeInsets.fromLTRB(
                      horizontalPadding,
                      AppSpacing.xl,
                      10,
                      AppSpacing.sm,
                    ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: AppTextStyles.subsection),
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.close,
                    semanticLabel: context.l10n.actionClose,
                    onPressed: onClose ?? () => Navigator.maybePop(context),
                  ),
                ],
              ),
            ),
            Flexible(child: child),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  horizontalPadding,
                  AppSpacing.sm,
                  horizontalPadding,
                  AppSpacing.xxl,
                ),
                child: SizedBox(width: double.infinity, child: footer),
              ),
          ],
        ),
        if (scope != null && !scope.isDialog && !dense)
          const Positioned(
            top: 9,
            left: 0,
            right: 0,
            child: Center(child: _Grabber()),
          ),
      ],
    );

    if (scope != null) return body;
    return GlassSurface(tint: GlassTint.dense, child: body);
  }
}

/// The rows of a short menu inside a dense [GlassSheet].
class GlassSheetOptions extends StatelessWidget {
  const GlassSheetOptions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      child: Column(spacing: AppSpacing.xxxs, children: children),
    );
  }
}

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 44,
    height: AppSpacing.xxs,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.indicator,
        borderRadius: AppRadius.pillAll,
      ),
    ),
  );
}

/// Tells a [GlassSheet] that it already sits on a surface, and of which kind.
class _GlassModalScope extends InheritedWidget {
  const _GlassModalScope({required this.isDialog, required super.child});

  final bool isDialog;

  static _GlassModalScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GlassModalScope>();

  @override
  bool updateShouldNotify(_GlassModalScope oldWidget) =>
      oldWidget.isDialog != isDialog;
}
