import 'package:flutter/painting.dart';

import 'app_colors.dart';

abstract final class AppGradients {
  static const LinearGradient screenBackground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.background, AppColors.backgroundDeep],
  );

  static const LinearGradient topScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.65, 1.0],
    colors: [
      AppColors.scrimMedium,
      AppColors.scrimFaint,
      AppColors.transparent,
    ],
  );

  static const LinearGradient bottomScrim = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    stops: [0.0, 0.65, 1.0],
    colors: [AppColors.scrimStrong, AppColors.scrimSoft, AppColors.transparent],
  );

  static const BoxDecoration screenBackgroundDecoration = BoxDecoration(
    gradient: screenBackground,
  );
}
