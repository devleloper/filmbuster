import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

import '../../core/utils/tmdb_image_url.dart';
import '../theme/app_theme.dart';

/// Decorative artwork for a bundled (`asset:…`), TMDB or absolute [path],
/// decoded at its display size.
///
/// [placeholder] shows while a network image loads and [fallback] when the
/// image is missing or broken; both fill the image's box and default to a
/// plain surface.
class MediaImage extends StatelessWidget {
  /// A poster, requested in the smallest TMDB poster size that covers
  /// [width] in physical pixels.
  const MediaImage({
    super.key,
    required this.path,
    required this.width,
    this.height,
    this.placeholder,
    this.fallback,
  }) : color = null,
       colorBlendMode = null,
       alignment = Alignment.center,
       _isBackdrop = false;

  /// A backdrop, requested in the smallest TMDB backdrop size that covers the
  /// box in physical pixels.
  const MediaImage.backdrop({
    super.key,
    required this.path,
    required this.width,
    this.height,
    this.color,
    this.colorBlendMode,
    this.alignment = Alignment.center,
    this.placeholder,
    this.fallback,
  }) : _isBackdrop = true;

  final String? path;
  final double width;
  final double? height;

  /// Blended into the image with [colorBlendMode], for example to dim it
  /// without an `Opacity` layer.
  final Color? color;
  final BlendMode? colorBlendMode;

  /// The part of the picture that stays when the box crops it.
  final Alignment alignment;

  final Widget? placeholder;
  final Widget? fallback;

  final bool _isBackdrop;

  static const double _backdropAspectRatio = 16 / 9;

  /// How wide the whole picture is once it covers the box. A box taller than
  /// a backdrop crops its sides.
  double get _pictureWidth => _isBackdrop
      ? math.max(width, (height ?? 0) * _backdropAspectRatio)
      : width;

  @override
  Widget build(BuildContext context) {
    // Width only, so the decoded image keeps its aspect ratio.
    final decodeWidth = (_pictureWidth * MediaQuery.devicePixelRatioOf(context))
        .ceil();
    final asset = TmdbImageUrl.bundledAsset(path);
    final url = _networkUrl(decodeWidth);
    final fallbackWidget = _fillBox(fallback);

    final Widget image;
    if (asset != null) {
      image = Image.asset(
        asset,
        width: width,
        height: height,
        fit: BoxFit.cover,
        alignment: alignment,
        color: color,
        colorBlendMode: colorBlendMode,
        cacheWidth: decodeWidth,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallbackWidget,
      );
    } else if (url != null) {
      image = CachedNetworkImage(
        imageUrl: url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        alignment: alignment,
        color: color,
        colorBlendMode: colorBlendMode,
        memCacheWidth: decodeWidth,
        placeholder: (_, _) => _fillBox(placeholder),
        errorWidget: (_, _, _) => fallbackWidget,
      );
    } else {
      image = fallbackWidget;
    }

    return ExcludeSemantics(child: image);
  }

  String? _networkUrl(int decodeWidth) => TmdbImageUrl.build(
    path,
    size: _isBackdrop
        ? TmdbImageUrl.backdropSizeFor(decodeWidth)
        : TmdbImageUrl.posterSizeFor(decodeWidth),
  );

  Widget _fillBox(Widget? child) => SizedBox(
    width: width,
    height: height,
    child: child ?? const ColoredBox(color: AppColors.surfaceRaised),
  );
}
