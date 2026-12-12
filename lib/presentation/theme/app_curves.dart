import 'package:flutter/animation.dart';

/// Motion curves for transitions; none use elastic or bounce overshoot.
abstract final class AppCurves {
  /// Elements arriving or moving into place.
  static const Curve standard = Curves.easeOutCubic;

  /// Elements leaving the screen.
  static const Curve exit = Curves.easeInCubic;

  /// State flipping in place, such as a sliding switch thumb.
  static const Curve emphasized = Curves.easeInOutCubic;

  /// Decelerating motion arriving at rest.
  static const Curve decelerate = Curves.easeOutCubic;
}
