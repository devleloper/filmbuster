import 'dart:math' as math;

import '../../../../core/utils/responsive.dart';

/// How large the showcase is in a window. It follows the window's height, so
/// the first shelf stays in view below it.
class ShowcaseMetrics {
  const ShowcaseMetrics._({
    required this.stillHeight,
    required this.height,
    required this.titleTop,
    required this.titleSize,
    required this.isLow,
  });

  factory ShowcaseMetrics.of(ResponsiveLayout layout) {
    final window = layout.size.height;
    switch (layout.breakpoint) {
      case ResponsiveBreakpoint.compact:
        final still = math.max(_minHeight, window * 0.6126).roundToDouble();
        return ShowcaseMetrics._(
          stillHeight: still,
          height: still + 38,
          titleTop: 0,
          titleSize: 54,
          isLow: false,
        );
      case ResponsiveBreakpoint.medium:
      case ResponsiveBreakpoint.expanded:
        final isLow = window < _lowWindow;
        final still = math
            .max(isLow ? _lowMinHeight : _minHeight, window * 0.643)
            .roundToDouble();
        return ShowcaseMetrics._(
          stillHeight: still,
          height: still - 22,
          titleTop: isLow ? 76 : math.min(window * 0.175 - 17, _maxTitleTop),
          titleSize: (window * 0.107)
              .clamp(44, layout.isExpanded ? 116 : 68)
              .roundToDouble(),
          isLow: isLow,
        );
    }
  }

  static const double _minHeight = 380;
  static const double _lowMinHeight = 250;
  static const double _maxTitleTop = 170;

  /// Below this height a wide showcase keeps only the title, its facts and
  /// the controls.
  static const double _lowWindow = 600;

  final double stillHeight;

  /// The least height of the showcase with its controls.
  final double height;

  /// Top of the title on wide windows. On phones the texts stand on the
  /// bottom edge instead.
  final double titleTop;
  final double titleSize;
  final bool isLow;
}
