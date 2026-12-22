import 'package:flutter/widgets.dart';

import '../../theme/app_theme.dart';
import 'ambient_palette.dart';
import 'film_tone.dart';
import 'light_spot.dart';

/// Soft light of a film's colour behind its artwork. Moves to the next film's
/// colour when [picture] changes.
class AmbientLight extends StatelessWidget {
  const AmbientLight({
    super.key,
    required this.picture,
    required this.opacity,
    required this.blur,
    this.palette,
  });

  /// Path of the poster whose colour to use.
  final String? picture;
  final double opacity;

  /// Standard deviation of the blur.
  final double blur;
  final AmbientPalette? palette;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: FilmTone(
      picture: picture,
      palette: palette,
      builder: (context, tone) => TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: tone ?? AppColors.background),
        duration: AppMotion.fade(context, AppDurations.ambient),
        curve: AppCurves.enter,
        builder: (context, color, _) =>
            LightSpot(color: color!, opacity: opacity, blur: blur),
      ),
    ),
  );
}
