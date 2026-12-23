import 'package:flutter/widgets.dart';

import '../../../core/utils/responsive.dart';
import '../../theme/app_theme.dart';
import '../ambient/ambient_light.dart';

/// Sets a [picture] into the top of a page: darkens it where text lies, adds
/// the film's light and lets it dissolve into the background.
class FilmStill extends StatelessWidget {
  const FilmStill({
    super.key,
    required this.size,
    required this.poster,
    required this.picture,
  });

  final Size size;

  /// Path of the poster that gives the light its colour.
  final String? poster;
  final Widget picture;

  static const double _blendShare = 0.25;

  @override
  Widget build(BuildContext context) {
    final compact = ResponsiveLayout.of(context).isCompact;
    final Size(:width, :height) = size;
    return SizedBox.fromSize(
      size: size,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned.fill(child: picture),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: compact
                      ? AppGradients.stillDepth
                      : AppGradients.stillDepthWide,
                ),
              ),
            ),
            Positioned(
              left: width * -0.18,
              top: height * 0.59,
              width: width * 0.66,
              height: height * 0.3,
              child: AmbientLight(
                picture: poster,
                opacity: compact ? 0.28 : 0.24,
                blur: height * 0.09,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: height * _blendShare,
              child: const DecoratedBox(
                decoration: BoxDecoration(gradient: AppGradients.dissolve),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
