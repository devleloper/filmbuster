import 'package:flutter/painting.dart';

import 'app_colors.dart';

abstract final class AppShadows {
  /// Lifts controls and indicators that float over video off the frame.
  static const List<BoxShadow> overVideo = [
    BoxShadow(
      color: AppColors.scrimFaint,
      blurRadius: 12,
      spreadRadius: 1,
      offset: Offset(0, 4),
    ),
  ];

  /// Under glass. Drawn outside only: glass lets the shadow through.
  static const List<BoxShadow> glass = [
    BoxShadow(
      color: AppColors.shadow,
      blurRadius: 18,
      offset: Offset(0, 6),
      blurStyle: BlurStyle.outer,
    ),
  ];

  /// Under a poster that lies on a still.
  static const List<BoxShadow> poster = [
    BoxShadow(
      color: AppColors.shadowStrong,
      blurRadius: 26,
      offset: Offset(0, 10),
    ),
  ];

  /// Separates floating messages from the content under them.
  static const List<BoxShadow> floating = [
    BoxShadow(
      color: AppColors.scrimFaint,
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];
}
