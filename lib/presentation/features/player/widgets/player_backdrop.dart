import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../../../../domain/models/tmdb_movie.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ambient/ambient_light.dart';
import '../../../widgets/media_image.dart';

/// The page around the video on an upright phone: a blurred reflection of the
/// film's still and a pool of its light. Without a picture only the light is
/// left.
class PlayerBackdrop extends StatelessWidget {
  const PlayerBackdrop({
    super.key,
    required this.movie,
    required this.videoFrame,
  });

  final TmdbMovie? movie;
  final Rect videoFrame;

  static const double _lightOpacity = 0.25;
  static const double _lightBlur = 108;
  static const double _lightHeight = 360;
  static const Offset _lightOffset = Offset(-120, 72);

  static const _tint = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.playerTintTop,
      AppColors.playerTintMiddle,
      AppColors.playerTintBottom,
    ],
  );

  @override
  Widget build(BuildContext context) {
    final picture = movie?.backdropPath ?? movie?.posterPath;
    return ColoredBox(
      color: AppColors.playerBackground,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (picture != null) _Reflection(picture: picture),
            const DecoratedBox(decoration: BoxDecoration(gradient: _tint)),
            Positioned(
              left: _lightOffset.dx,
              right: 0,
              top: videoFrame.top + _lightOffset.dy,
              height: _lightHeight,
              child: AmbientLight(
                picture: movie?.posterPath,
                opacity: _lightOpacity,
                blur: _lightBlur,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The blur hides every detail, so the picture is decoded at a fraction of
/// its size on screen and scaled up. It is a still, never the running video,
/// and sits in a layer of its own.
class _Reflection extends StatelessWidget {
  const _Reflection({required this.picture});

  final String picture;

  static const double _reduction = 8;
  static const double _blur = 42;
  static const double _opacity = 0.52;

  /// How far the picture reaches past the window, which keeps the soft edge
  /// of the blur out of sight.
  static const _bleed = EdgeInsets.symmetric(horizontal: 50, vertical: 32);

  @override
  Widget build(BuildContext context) {
    final size = _bleed.inflateSize(MediaQuery.sizeOf(context)) / _reduction;
    return Positioned(
      left: -_bleed.left,
      right: -_bleed.right,
      top: -_bleed.top,
      bottom: -_bleed.bottom,
      child: RepaintBoundary(
        child: Opacity(
          opacity: _opacity,
          child: FittedBox(
            fit: BoxFit.fill,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: _blur / _reduction,
                sigmaY: _blur / _reduction,
              ),
              child: MediaImage.backdrop(
                path: picture,
                width: size.width,
                height: size.height,
                placeholder: const SizedBox.expand(),
                fallback: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
