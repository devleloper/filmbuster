import 'dart:math' as math;

import '../../../../core/utils/responsive.dart';

/// How a film's page starts in a window: the still, and the poster with the
/// title standing on it.
class FilmPageMetrics {
  const FilmPageMetrics._({required this.stillHeight, required this.factsTop});

  factory FilmPageMetrics.of(ResponsiveLayout layout) {
    final window = layout.size.height;
    if (layout.isCompact) {
      final still = math.max(_minStillHeight, window * 0.58).roundToDouble();
      return FilmPageMetrics._(
        stillHeight: still,
        factsTop: math.max(layout.glassButtonTop + 56, still - 196),
      );
    }
    return FilmPageMetrics._(
      stillHeight: math.max(_minStillHeight, window * 0.85).roundToDouble(),
      // Low windows give up the space above the poster first.
      factsTop: math.max(
        layout.glassButtonTop + 60,
        math.min(window * 0.2833 - 80, window * 0.1944),
      ),
    );
  }

  static const double _minStillHeight = 340;

  final double stillHeight;
  final double factsTop;
}
