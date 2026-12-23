import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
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
      image = _RetryableCachedImage(
        url: url,
        width: width,
        height: height,
        alignment: alignment,
        color: color,
        colorBlendMode: colorBlendMode,
        decodeWidth: decodeWidth,
        placeholder: _fillBox(placeholder),
        fallback: fallbackWidget,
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

/// Automatically retries transient network image failures with short
/// exponential backoff so Wi-Fi hiccups or browser connection-pool pressure
/// never leave a poster stuck permanently on the broken-image placeholder.
class _RetryableCachedImage extends StatefulWidget {
  const _RetryableCachedImage({
    required this.url,
    required this.width,
    required this.height,
    required this.alignment,
    required this.color,
    required this.colorBlendMode,
    required this.decodeWidth,
    required this.placeholder,
    required this.fallback,
  });

  final String url;
  final double width;
  final double? height;
  final Alignment alignment;
  final Color? color;
  final BlendMode? colorBlendMode;
  final int decodeWidth;
  final Widget placeholder;
  final Widget fallback;

  @override
  State<_RetryableCachedImage> createState() => _RetryableCachedImageState();
}

class _RetryableCachedImageState extends State<_RetryableCachedImage> {
  static const int _maxRetries = 3;

  int _attempt = 0;
  Timer? _retryTimer;

  @override
  void didUpdateWidget(covariant _RetryableCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _retryTimer?.cancel();
      _retryTimer = null;
      _attempt = 0;
    }
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  void _scheduleRetry() {
    if (_retryTimer != null || _attempt >= _maxRetries) return;
    final delay = AppDurations.imageRetryBase * (1 << _attempt);
    final failedUrl = widget.url;
    final failedDecodeWidth = widget.decodeWidth;
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (!mounted || widget.url != failedUrl) return;
      _evictFailedEntry(failedUrl, failedDecodeWidth);
      setState(() => _attempt++);
    });
  }

  static void _evictFailedEntry(String url, int decodeWidth) {
    final cache = PaintingBinding.instance.imageCache;
    final baseProvider = CachedNetworkImageProvider(url);
    cache.evict(baseProvider);
    cache.evict(ResizeImage(baseProvider, width: decodeWidth));
    if (!kIsWeb) {
      unawaited(CachedNetworkImage.evictFromCache(url));
    }
  }

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      key: ValueKey('${widget.url}#$_attempt'),
      imageUrl: widget.url,
      width: widget.width,
      height: widget.height,
      fit: BoxFit.cover,
      alignment: widget.alignment,
      color: widget.color,
      colorBlendMode: widget.colorBlendMode,
      memCacheWidth: widget.decodeWidth,
      placeholder: (_, _) => widget.placeholder,
      errorWidget: (_, _, _) {
        if (_attempt < _maxRetries) {
          _scheduleRetry();
        }
        return widget.fallback;
      },
    );
  }
}
