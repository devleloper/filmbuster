import 'package:flutter/widgets.dart';

import '../../theme/app_theme.dart';
import '../app_focusable.dart';
import '../glass_surface.dart';
import 'app_tab.dart';

/// Frosted navigation between the tabs: a floating bar with labels at the
/// bottom, or an icon rail on the left edge of wide layouts.
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    super.key,
    required this.currentTab,
    required this.onTap,
    this.tabs = AppTab.defaultTabs,
    this.minimized = false,
  }) : focusNodes = const {},
       _rail = false;

  const GlassNavBar.rail({
    super.key,
    required this.currentTab,
    required this.onTap,
    this.tabs = AppTab.defaultTabs,
    this.focusNodes = const {},
  }) : minimized = false,
       _rail = true;

  final AppTab currentTab;
  final ValueChanged<AppTab> onTap;

  /// Visible tabs in display order.
  final List<AppTab> tabs;
  final Map<AppTab, FocusNode> focusNodes;

  /// Safari-style compact pill used while scrolling down on touch screens.
  final bool minimized;

  final bool _rail;

  static const double barHeight = 60;
  static const double minimizedBarHeight = 44;
  static const double railWidth = 60;

  static const BorderRadius _radius = BorderRadius.all(
    Radius.circular(barHeight / 2),
  );
  static const BorderRadius _minimizedRadius = BorderRadius.all(
    Radius.circular(minimizedBarHeight / 2),
  );

  /// Space between the panel's edge and its items, border included.
  static const double _inset = 6;

  @override
  Widget build(BuildContext context) {
    final compactInactive = tabs.length > 2;
    final items = [
      for (final tab in tabs)
        _rail
            ? _RailItem(
                tab: tab,
                isActive: tab == currentTab,
                onTap: () => onTap(tab),
                focusNode: focusNodes[tab],
              )
            : Flexible(
                flex: !minimized && compactInactive && tab != currentTab
                    ? 0
                    : 1,
                child: _BarItem(
                  tab: tab,
                  isActive: tab == currentTab,
                  showLabel:
                      !minimized && (!compactInactive || tab == currentTab),
                  minimized: minimized,
                  onTap: () => onTap(tab),
                ),
              ),
    ];
    final targetPadding = _rail
        ? const EdgeInsets.symmetric(horizontal: _inset, vertical: 10)
        : minimized
        ? const EdgeInsets.symmetric(horizontal: 6, vertical: 4)
        : const EdgeInsets.symmetric(horizontal: 7, vertical: _inset);
    return GlassSurface(
      tint: GlassTint.dense,
      borderRadius: minimized && !_rail ? _minimizedRadius : _radius,
      padding: EdgeInsets.zero,
      child: AnimatedPadding(
        duration: AppDurations.medium,
        curve: Curves.easeOutCubic,
        padding: targetPadding,
        child: Flex(
          direction: _rail ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          spacing: minimized && !_rail ? AppSpacing.xxs : AppSpacing.xs,
          children: items,
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.tab,
    required this.isActive,
    required this.showLabel,
    required this.minimized,
    required this.onTap,
  });

  final AppTab tab;
  final bool isActive;
  final bool showLabel;
  final bool minimized;
  final VoidCallback onTap;

  static const double _minLabeledWidth = 96;
  static const double _iconOnlyWidth = 48;
  static const double _narrowIconOnlyWidth = 44;
  static const double _minimizedSize = 36;
  static const double _height = 48;
  static const double _iconSize = 21;
  static const double _minimizedIconSize = 17;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.accent : AppColors.textSecondary;
    final label = tab.localizedLabel(context);
    final isNarrow = MediaQuery.sizeOf(context).width < 360;
    final minWidth = minimized
        ? _minimizedSize
        : showLabel
        ? (isNarrow ? 76.0 : _minLabeledWidth)
        : (isNarrow ? _narrowIconOnlyWidth : _iconOnlyWidth);
    final height = minimized ? _minimizedSize : _height;

    return AppFocusable(
      onPressed: onTap,
      semanticLabel: label,
      selected: isActive,
      borderRadius: AppRadius.sheetAll,
      builder: (context, state, child) => AnimatedContainer(
        duration: AppDurations.medium,
        curve: Curves.easeOutCubic,
        constraints: BoxConstraints(
          minWidth: minWidth,
          minHeight: height,
          maxHeight: height,
        ),
        padding: showLabel
            ? const EdgeInsets.symmetric(horizontal: AppSpacing.md)
            : EdgeInsets.zero,
        decoration: BoxDecoration(
          color: isActive || state.hovered
              ? AppColors.selectedFill
              : AppColors.transparent,
          borderRadius: AppRadius.sheetAll,
        ),
        child: child,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(
              end: minimized ? _minimizedIconSize : _iconSize,
            ),
            duration: AppDurations.medium,
            curve: Curves.easeOutCubic,
            builder: (context, size, _) => Icon(
              isActive ? tab.activeIcon : tab.icon,
              size: size,
              color: color,
            ),
          ),
          Flexible(
            child: AnimatedSize(
              duration: AppDurations.medium,
              curve: Curves.easeOutCubic,
              alignment: AlignmentDirectional.centerStart,
              child: showLabel
                  ? AnimatedOpacity(
                      duration: AppDurations.fast,
                      opacity: showLabel ? 1 : 0,
                      child: Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.xs),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: AppTextStyles.meta.copyWith(color: color),
                            // The bar has a fixed height; the label still grows
                            // with the user's text size up to what fits.
                            textScaler: MediaQuery.textScalerOf(
                              context,
                            ).clamp(maxScaleFactor: 1.3),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.tab,
    required this.isActive,
    required this.onTap,
    this.focusNode,
  });

  final AppTab tab;
  final bool isActive;
  final VoidCallback onTap;
  final FocusNode? focusNode;

  static const Size _size = Size(48, 50);
  static const Size _markerSize = Size(4, 16);

  @override
  Widget build(BuildContext context) {
    return AppFocusable(
      onPressed: onTap,
      semanticLabel: tab.localizedLabel(context),
      selected: isActive,
      focusNode: focusNode,
      borderRadius: AppRadius.sheetAll,
      builder: (context, state, child) => Container(
        width: _size.width,
        height: _size.height,
        decoration: BoxDecoration(
          color: isActive || state.hovered
              ? AppColors.selectedFill
              : AppColors.transparent,
          borderRadius: AppRadius.sheetAll,
        ),
        child: child,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            isActive ? tab.activeIcon : tab.icon,
            size: AppSizes.iconMd,
            color: isActive ? AppColors.accent : AppColors.textSecondary,
          ),
          // A second cue besides colour for the active tab.
          if (isActive)
            Positioned(
              left: 1,
              child: SizedBox.fromSize(
                size: _markerSize,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: AppRadius.pillAll,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
