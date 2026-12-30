import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'app_colors.dart';

abstract final class AppGradients {
  /// Darkens a full-width still behind the header and the text below while
  /// leaving a wide, luminous cinema window across the upper-middle frame.
  static final LinearGradient stillDepth = _background(
    down: true,
    stops: const [0, 0.22, 0.44, 0.68, 0.86, 1],
    alphas: const [0.56, 0.08, 0.04, 0.56, 0.94, 1],
  );

  static final LinearGradient stillDepthWide = _background(
    down: true,
    stops: const [0, 0.21, 0.45, 0.76, 1],
    alphas: const [0.66, 0.02, 0.01, 0.67, 1],
  );

  /// Fades the side of a still that the text runs over. [reach] moves the
  /// clear part away from the text by that share of the still.
  static LinearGradient stillSide({double reach = 0}) => _background(
    stops: [0, 0.09, math.min(0.37 + reach, 1), math.min(0.61 + reach, 1), 1],
    alphas: const [1, 0.92, 0.65, 0, 0.03],
  );

  /// Clears sooner, for a subject on the left of its still.
  static LinearGradient stillSideNarrow({double reach = 0}) => _background(
    stops: [0, 0.09, math.min(0.29 + reach, 1), math.min(0.61 + reach, 1), 1],
    alphas: const [1, 0.92, 0.16, 0, 0.03],
  );

  /// The end of a still, down into the page's background.
  static const LinearGradient dissolve = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.75, 1],
    colors: [AppColors.backgroundClear, AppColors.background],
  );

  /// Behind a floating navigation bar.
  static final LinearGradient dock = _background(
    down: true,
    stops: const [0, 0.5, 1],
    alphas: const [0, 0.86, 1],
  );

  /// Sinks the still at the top of a film card into the card.
  static final LinearGradient cardDepth = _fade(
    AppColors.card,
    down: true,
    stops: const [0, 0.33, 0.94, 1],
    alphas: const [0.02, 0.07, 1, 1],
  );

  /// The same for a still on the right of the card.
  static final LinearGradient cardDepthWide = _fade(
    AppColors.card,
    stops: const [0, 0.23, 0.49, 0.76, 1],
    alphas: const [1, 1, 0.77, 0.03, 0.02],
  );

  /// Darkens the bottom of a wide film card.
  static final LinearGradient cardVignette = _fade(
    AppColors.background,
    down: true,
    stops: const [0, 0.47, 1],
    alphas: const [0, 0.03, 0.75],
  );

  static LinearGradient _background({
    required List<double> stops,
    required List<double> alphas,
    bool down = false,
  }) => _fade(AppColors.background, stops: stops, alphas: alphas, down: down);

  static LinearGradient _fade(
    Color color, {
    required List<double> stops,
    required List<double> alphas,
    bool down = false,
  }) => LinearGradient(
    begin: down ? Alignment.topCenter : Alignment.centerLeft,
    end: down ? Alignment.bottomCenter : Alignment.centerRight,
    stops: stops,
    colors: [for (final alpha in alphas) color.withValues(alpha: alpha)],
  );
}
