import 'package:flutter/widgets.dart';

import '../../../core/utils/responsive.dart';
import '../../theme/app_theme.dart';
import '../ambient/light_spot.dart';
import '../window/page_fade.dart';

/// Sets a [picture] into the top of a page: darkens it where text lies, adds a
/// warm light and lets it dissolve into the background.
class FilmStill extends StatelessWidget {
  const FilmStill({super.key, required this.size, required this.picture});

  final Size size;

  final Widget picture;

  @override
  Widget build(BuildContext context) {
    final compact = ResponsiveLayout.of(context).isCompact;
    final Size(:width, :height) = size;
    return SizedBox.fromSize(
      size: size,
      child: ClipRect(
        child: PageFade(
          gradient: AppGradients.dissolve,
          child: Stack(
            children: [
              Positioned.fill(
                child: PageFade(
                  gradient: compact
                      ? AppGradients.stillDepth
                      : AppGradients.stillDepthWide,
                  child: picture,
                ),
              ),
              Positioned(
                left: width * (compact ? -0.22 : -0.18),
                top: height * (compact ? 0.56 : 0.59),
                width: width * (compact ? 0.86 : 0.66),
                height: height * (compact ? 0.34 : 0.3),
                child: LightSpot(
                  color: AppColors.ambient,
                  opacity: compact ? 0.34 : 0.24,
                  blur: height * 0.09,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
