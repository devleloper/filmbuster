import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Window-width classes, from the narrowest up.
enum ResponsiveBreakpoint {
  /// Phones: four columns, navigation at the bottom.
  compact(0),

  /// Large phones on their side and tablets.
  medium(650),

  /// Desktops and tablets on their side: twelve columns and room for a rail.
  expanded(1000);

  const ResponsiveBreakpoint(this.minWidth);

  final double minWidth;

  static ResponsiveBreakpoint forWidth(double width) =>
      values.lastWhere((breakpoint) => width >= breakpoint.minWidth);
}

/// Page geometry for the current window. Sizes are logical pixels chosen per
/// width class; nothing is multiplied by the window size.
class ResponsiveLayout {
  const ResponsiveLayout._(this.breakpoint, this.size, this._safeArea);

  /// The widest a paragraph of body text gets; longer lines are hard to read.
  static const double maxTextWidth = 720;

  /// The widest a list of search results gets.
  static const double maxResultsWidth = 780;

  /// The widest a page of reference text gets.
  static const double maxDocumentWidth = 830;

  /// Left edge of the content on wide windows, clear of the navigation rail.
  static const double contentAxis = 128;

  /// [contentAxis] where the text lies on a film's still.
  static const double stillAxis = 120;

  /// [contentAxis] on a film's page.
  static const double filmAxis = 110;

  static const double _safeAreaGap = 8;

  final ResponsiveBreakpoint breakpoint;
  final Size size;
  final EdgeInsets _safeArea;

  static ResponsiveLayout of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return ResponsiveLayout._(
      ResponsiveBreakpoint.forWidth(size.width),
      size,
      MediaQuery.paddingOf(context),
    );
  }

  bool get isCompact => breakpoint == ResponsiveBreakpoint.compact;
  bool get isExpanded => breakpoint == ResponsiveBreakpoint.expanded;

  /// The value for the current width class; [medium] defaults to [compact].
  T pick<T>({required T compact, T? medium, required T expanded}) =>
      switch (breakpoint) {
        ResponsiveBreakpoint.compact => compact,
        ResponsiveBreakpoint.medium => medium ?? compact,
        ResponsiveBreakpoint.expanded => expanded,
      };

  /// Distance from the window's left edge to the content.
  double get leadingMargin => _leadingFrom(contentAxis);

  /// [leadingMargin] where the text lies on a film's still.
  double get stillMargin => _leadingFrom(stillAxis);

  /// [leadingMargin] on a film's page.
  double get filmMargin => _leadingFrom(filmAxis);

  double _leadingFrom(double axis) =>
      _clear(pick(compact: 20, medium: 40, expanded: axis), _safeArea.left);

  /// Distance from the content to the window's right edge.
  double get trailingMargin =>
      _clear(pick(compact: 20, medium: 40, expanded: 48), _safeArea.right);

  EdgeInsets get pageMargins =>
      EdgeInsets.only(left: leadingMargin, right: trailingMargin);

  EdgeInsets get filmMargins =>
      EdgeInsets.only(left: filmMargin, right: trailingMargin);

  /// Top of the row that holds the header or back button.
  double get headerTop =>
      math.max(_safeArea.top, pick(compact: 40, medium: 28, expanded: 28));

  /// Top of the back button on screens pushed over the tabs.
  double get backButtonTop =>
      math.max(_safeArea.top, pick(compact: 42, medium: 30, expanded: 30));

  /// Top of a glass back button that lies on a picture.
  double get glassButtonTop =>
      math.max(_safeArea.top, pick(compact: 42, medium: 28, expanded: 34));

  double get posterCardWidth => switch (breakpoint) {
    ResponsiveBreakpoint.compact => 118,
    ResponsiveBreakpoint.medium => 146,
    // Six posters fill the row.
    ResponsiveBreakpoint.expanded =>
      ((size.width - contentAxis - 56 - 5 * posterGap) / 6).floorToDouble(),
  };

  double get posterCardHeight => (posterCardWidth * 3 / 2).roundToDouble();

  double get posterGap => pick(compact: 12, medium: 12, expanded: 20);

  static double _clear(double margin, double safeInset) =>
      safeInset == 0 ? margin : math.max(margin, safeInset + _safeAreaGap);
}
