import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../navigation/app_tab.dart';
import '../navigation/glass_nav_bar.dart';

/// Root scaffold of the tab shell: a floating bottom bar on touch layouts, a
/// rail on the left in leanback.
///
/// The body sees the space taken by the navigation as safe-area padding, so
/// `MediaQuery.paddingOf` keeps content clear of it.
class AdaptiveScaffold extends StatelessWidget {
  const AdaptiveScaffold({
    super.key,
    required this.leanback,
    required this.body,
    required this.currentTab,
    required this.onTap,
    this.tabs = AppTab.defaultTabs,
    this.railFocusNodes = const {},
  });

  final bool leanback;
  final Widget body;

  final AppTab currentTab;
  final ValueChanged<AppTab> onTap;

  /// Visible tabs in display order.
  final List<AppTab> tabs;

  final Map<AppTab, FocusNode> railFocusNodes;

  static const double _railMargin = 24;

  /// Left inset of the body beside the rail: the rail and a gap after it.
  static const double leanbackContentInset =
      _railMargin + GlassNavBar.railWidth + AppSpacing.lg;

  @override
  Widget build(BuildContext context) {
    if (!leanback) {
      return _TouchScaffold(
        body: body,
        currentTab: currentTab,
        onTap: onTap,
        tabs: tabs,
      );
    }
    return _LeanbackScaffold(
      body: body,
      currentTab: currentTab,
      onTap: onTap,
      tabs: tabs,
      railFocusNodes: railFocusNodes,
    );
  }
}

class _TouchScaffold extends StatefulWidget {
  const _TouchScaffold({
    required this.body,
    required this.currentTab,
    required this.onTap,
    required this.tabs,
  });

  final Widget body;
  final AppTab currentTab;
  final ValueChanged<AppTab> onTap;
  final List<AppTab> tabs;

  static const double _barMargin = AppSpacing.lg;

  /// Horizontal breathing room between the floating bar and the screen edges.
  static const double _sideMargin = AppSpacing.lg;

  /// Keeps the bar off the very edge on devices without a home indicator.
  static const double _minBarOffset = 28;
  static const double _minimizedMinOffset = 10;

  static double _barOffset(double safeBottom) =>
      math.max(_minBarOffset, safeBottom + _barMargin);

  static double _minimizedBarOffset(double safeBottom) =>
      math.max(_minimizedMinOffset, safeBottom + AppSpacing.xxs);

  static EdgeInsets _clearOfBar(EdgeInsets system) => system.copyWith(
    bottom: _barOffset(system.bottom) + GlassNavBar.barHeight + AppSpacing.lg,
  );

  @override
  State<_TouchScaffold> createState() => _TouchScaffoldState();
}

class _TouchScaffoldState extends State<_TouchScaffold> {
  static const double _expandTopPixels = 16;
  static const double _minimizeThreshold = 24;
  static const double _expandThreshold = 20;

  bool _minimized = false;
  double _downAccum = 0;
  double _upAccum = 0;

  void _setMinimized(bool value) {
    if (_minimized == value) return;
    setState(() => _minimized = value);
  }

  void _resetScroll() {
    _downAccum = 0;
    _upAccum = 0;
    _setMinimized(false);
  }

  @override
  void didUpdateWidget(_TouchScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentTab != widget.currentTab) {
      _resetScroll();
    }
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is! ScrollUpdateNotification) return false;
    if (notification.metrics.pixels <= _expandTopPixels) {
      _resetScroll();
      return false;
    }
    final delta = notification.scrollDelta ?? 0;
    if (delta > 0) {
      _downAccum += delta;
      _upAccum = 0;
      if (_downAccum >= _minimizeThreshold) {
        _setMinimized(true);
      }
    } else if (delta < 0) {
      _upAccum += -delta;
      _downAccum = 0;
      if (_upAccum >= _expandThreshold) {
        _setMinimized(false);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: Stack(
          children: [
            Positioned.fill(
              child: NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: _ShellBody(
                  reserve: _TouchScaffold._clearOfBar,
                  child: widget.body,
                ),
              ),
            ),
            AnimatedPositioned(
              duration: AppDurations.medium,
              curve: Curves.easeOutCubic,
              left: _TouchScaffold._sideMargin,
              right: _TouchScaffold._sideMargin,
              bottom: _minimized
                  ? _TouchScaffold._minimizedBarOffset(bottomInset)
                  : _TouchScaffold._barOffset(bottomInset),
              child: Center(
                child: FocusTraversalOrder(
                  order: const NumericFocusOrder(0),
                  child: FocusTraversalGroup(
                    child: GlassNavBar(
                      currentTab: widget.currentTab,
                      minimized: _minimized,
                      onTap: (tab) {
                        _resetScroll();
                        widget.onTap(tab);
                      },
                      tabs: widget.tabs,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeanbackScaffold extends StatefulWidget {
  const _LeanbackScaffold({
    required this.body,
    required this.currentTab,
    required this.onTap,
    required this.tabs,
    required this.railFocusNodes,
  });

  final Widget body;
  final AppTab currentTab;
  final ValueChanged<AppTab> onTap;
  final List<AppTab> tabs;
  final Map<AppTab, FocusNode> railFocusNodes;

  @override
  State<_LeanbackScaffold> createState() => _LeanbackScaffoldState();
}

class _LeanbackScaffoldState extends State<_LeanbackScaffold> {
  late bool _railHadFocus;

  bool get _railHasFocus =>
      widget.tabs.any((tab) => widget.railFocusNodes[tab]?.hasFocus ?? false);

  FocusNode? get _currentTabItem => widget.railFocusNodes[widget.currentTab];

  @override
  void initState() {
    super.initState();
    _railHadFocus = _railHasFocus;
    _listenTo(widget.railFocusNodes);
  }

  @override
  void didUpdateWidget(_LeanbackScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.railFocusNodes, oldWidget.railFocusNodes)) {
      _stopListeningTo(oldWidget.railFocusNodes);
      _listenTo(widget.railFocusNodes);
    }
  }

  @override
  void dispose() {
    _stopListeningTo(widget.railFocusNodes);
    super.dispose();
  }

  void _listenTo(Map<AppTab, FocusNode> nodes) {
    for (final node in nodes.values) {
      node.addListener(_onRailFocusChange);
    }
  }

  void _stopListeningTo(Map<AppTab, FocusNode> nodes) {
    for (final node in nodes.values) {
      node.removeListener(_onRailFocusChange);
    }
  }

  static EdgeInsets _clearOfRail(EdgeInsets system) => system.copyWith(
    left: math.max(system.left, AdaptiveScaffold.leanbackContentInset),
    bottom: math.max(system.bottom, AppSpacing.giant),
  );

  void _onRailFocusChange() {
    final railHasFocus = _railHasFocus;
    if (railHasFocus == _railHadFocus) return;
    _railHadFocus = railHasFocus;
    // Entering the rail lands on the current tab, whichever item the
    // directional move picked.
    if (railHasFocus) _focusCurrentTabItem();
  }

  void _focusCurrentTabItem() {
    final item = _currentTabItem;
    if (item != null && item.context != null && !item.hasFocus) {
      item.requestFocus();
    }
  }

  void _moveLeftOrToRail(_MoveLeftOrToRailIntent intent) {
    final primary = FocusManager.instance.primaryFocus;
    final moved = primary?.focusInDirection(TraversalDirection.left) ?? false;
    if (!moved && !_railHasFocus) _focusCurrentTabItem();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Shortcuts(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowLeft):
              _MoveLeftOrToRailIntent(),
        },
        child: Actions(
          actions: {
            _MoveLeftOrToRailIntent: CallbackAction<_MoveLeftOrToRailIntent>(
              onInvoke: _moveLeftOrToRail,
            ),
          },
          child: FocusTraversalGroup(
            policy: OrderedTraversalPolicy(),
            child: Stack(
              children: [
                Positioned.fill(
                  child: _ShellBody(reserve: _clearOfRail, child: widget.body),
                ),
                Positioned(
                  left: AdaptiveScaffold._railMargin,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: FocusTraversalOrder(
                      order: const NumericFocusOrder(0),
                      child: FocusTraversalGroup(
                        child: GlassNavBar.rail(
                          currentTab: widget.currentTab,
                          onTap: widget.onTap,
                          tabs: widget.tabs,
                          focusNodes: widget.railFocusNodes,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShellBody extends StatelessWidget {
  const _ShellBody({required this.reserve, required this.child});

  final EdgeInsets Function(EdgeInsets system) reserve;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return FocusTraversalOrder(
      order: const NumericFocusOrder(1),
      child: FocusTraversalGroup(
        child: MediaQuery(
          data: media.copyWith(
            padding: reserve(media.padding),
            viewPadding: reserve(media.viewPadding),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _MoveLeftOrToRailIntent extends Intent {
  const _MoveLeftOrToRailIntent();
}
