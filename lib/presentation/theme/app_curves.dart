import 'package:flutter/animation.dart';

/// Motion curves for transitions; none overshoot.
abstract final class AppCurves {
  /// Elements arriving or moving into place.
  static const Curve enter = Cubic(0.2, 0, 0, 1);

  /// Elements leaving the screen.
  static const Curve exit = Cubic(0.4, 0, 1, 1);
}
