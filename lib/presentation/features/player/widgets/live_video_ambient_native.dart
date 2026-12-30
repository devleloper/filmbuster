import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../theme/app_theme.dart';

/// Live blurred mirror of the active video frame (mirrors `VrCinemaScene`).
class LiveVideoAmbient extends StatelessWidget {
  const LiveVideoAmbient({super.key, required this.controller});

  final VideoController? controller;

  static const double _scale = 1.24;
  static const double _opacity = 0.78;
  static const double _blur = 28;

  @override
  Widget build(BuildContext context) {
    final active = controller;
    if (active == null) return const SizedBox.shrink();

    return RepaintBoundary(
      child: IgnorePointer(
        child: Transform.scale(
          scale: _scale,
          child: Opacity(
            opacity: _opacity,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: _blur,
                sigmaY: _blur,
                tileMode: TileMode.decal,
              ),
              child: Video(
                controller: active,
                controls: null,
                fill: AppColors.black,
                fit: BoxFit.cover,
                subtitleViewConfiguration: const SubtitleViewConfiguration(
                  visible: false,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
