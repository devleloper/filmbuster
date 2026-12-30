import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/ambient/light_spot.dart';
import '../../../widgets/media_image.dart';
import '../../../../domain/models/tmdb_movie.dart';
import 'live_video_ambient.dart';

/// Ambient background around the video on an upright phone:
/// - When [enabled] is false: pure `#000000` black.
/// - On native (`!kIsWeb`) with a live [videoController]: renders a scaled,
///   heavily blurred mirror of the playing video (matching VR cinema glow).
/// - On Web (`kIsWeb`): samples the active `<video>` onto a tiny CSS-blurred
///   `<canvas>` via [LiveVideoAmbient], with the blurred still underneath as
///   an instant/cross-origin fallback.
class PlayerBackdrop extends StatelessWidget {
  const PlayerBackdrop({
    super.key,
    required this.movie,
    required this.videoFrame,
    this.videoController,
    this.enabled = true,
  });

  final TmdbMovie? movie;
  final Rect videoFrame;
  final VideoController? videoController;
  final bool enabled;

  static const double _lightOpacity = 0.22;
  static const double _lightBlur = 108;
  static const double _lightHeight = 340;
  static const Offset _lightOffset = Offset(-120, 64);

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
    if (!enabled) {
      return const ColoredBox(color: AppColors.black);
    }
    final controller = videoController;
    final picture = movie?.backdropPath ?? movie?.posterPath;
    final useLiveVideo = kIsWeb || controller != null;

    return ColoredBox(
      color: AppColors.playerBackground,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (picture != null) _Reflection(picture: picture),
            if (useLiveVideo) LiveVideoAmbient(controller: controller),
            const DecoratedBox(decoration: BoxDecoration(gradient: _tint)),
            Positioned(
              left: _lightOffset.dx,
              right: 0,
              top: videoFrame.top + _lightOffset.dy,
              height: _lightHeight,
              child: const LightSpot(
                color: AppColors.ambient,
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

/// Blurred still reflection shown before playback starts or when a cross-origin
/// video stream cannot be sampled on Web.
class _Reflection extends StatelessWidget {
  const _Reflection({required this.picture});

  final String picture;

  static const double _reduction = 8;
  static const double _blur = 42;
  static const double _opacity = 0.52;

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
