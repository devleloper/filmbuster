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

  /// Global recovery signal triggered after exiting video playback (when mobile
  /// Safari may reset WebGL textures or drop in-flight image fetches).
  static final ValueNotifier<int> _recoveryEpoch = ValueNotifier<int>(0);

  /// Shared single [WidgetsBindingObserver] broadcasting app resumes to all
  /// mounted [MediaImage] instances (avoids one observer per poster card).
  static final _AppResumeNotifier _appResume = _AppResumeNotifier();

  /// Asks any currently failed [MediaImage] widgets to evict poisoned cache
  /// entries and reload cleanly.
  static void retryFailed() {
    _recoveryEpoch.value++;
  }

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
    // Width only, so the decoded image keeps its aspect ratio. On Web, cap DPR
    // at 2x so 3x mobile screens fetch crisp w342/w780 artwork (~3x lighter)
    // instead of oversized w500/w1280 files.
    final rawDpr = MediaQuery.devicePixelRatioOf(context);
    final effectiveDpr = kIsWeb ? math.min(rawDpr, 2.0) : rawDpr;
    final decodeWidth = (_pictureWidth * effectiveDpr).ceil();
    final asset = TmdbImageUrl.bundledAsset(path);
    final size = _imageSize(decodeWidth);
    final url = TmdbImageUrl.build(path, size: size);
    final proxyFallbackUrl = TmdbImageUrl.buildProxy(path, size: size);
    final fallbackWidget = _fillBox(fallback);
    final placeholderWidget = _fillBox(placeholder);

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
        proxyFallbackUrl: proxyFallbackUrl == url ? null : proxyFallbackUrl,
        width: width,
        height: height,
        alignment: alignment,
        color: color,
        colorBlendMode: colorBlendMode,
        decodeWidth: decodeWidth,
        placeholder: placeholderWidget,
        fallback: fallbackWidget,
      );
    } else {
      image = fallbackWidget;
    }

    return ExcludeSemantics(child: image);
  }

  TmdbImageSize _imageSize(int decodeWidth) => _isBackdrop
      ? TmdbImageUrl.backdropSizeFor(decodeWidth)
      : TmdbImageUrl.posterSizeFor(decodeWidth);

  Widget _fillBox(Widget? child) => SizedBox(
    width: width,
    height: height,
    child: child ?? const ColoredBox(color: AppColors.surfaceRaised),
  );
}

/// Single shared lifecycle observer so poster grids register at most one
/// [WidgetsBindingObserver] instead of one per visible card.
final class _AppResumeNotifier extends ChangeNotifier
    with WidgetsBindingObserver {
  bool _registered = false;

  void retain() {
    if (_registered) return;
    WidgetsBinding.instance.addObserver(this);
    _registered = true;
  }

  void releaseIfEmpty() {
    if (_registered && !hasListeners) {
      WidgetsBinding.instance.removeObserver(this);
      _registered = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      notifyListeners();
    }
  }
}

/// Retries transient network image failures with short backoff, falls back to
/// the backend image proxy URL if `image.tmdb.org` is unreachable, and recovers
/// automatically on app resume or after leaving the video player.
class _RetryableCachedImage extends StatefulWidget {
  const _RetryableCachedImage({
    required this.url,
    required this.proxyFallbackUrl,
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
  final String? proxyFallbackUrl;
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
  static const int _maxPrimaryRetries = 2;
  static const int _maxProxyRetries = 2;

  int _attempt = 0;
  bool _useProxyFallback = false;
  bool _exhausted = false;
  Timer? _retryTimer;

  String get _activeBaseUrl =>
      (_useProxyFallback ? widget.proxyFallbackUrl : null) ?? widget.url;

  String get _activeUrl {
    final base = _activeBaseUrl;
    // On Web, append a retry query parameter so Safari does not replay a
    // failed in-memory network entry on subsequent attempts.
    if (!kIsWeb || _attempt == 0) return base;
    final sep = base.contains('?') ? '&' : '?';
    return '$base${sep}_r=$_attempt';
  }

  int get _maxRetriesForPhase =>
      _useProxyFallback ? _maxProxyRetries : _maxPrimaryRetries;

  @override
  void initState() {
    super.initState();
    MediaImage._appResume.retain();
    MediaImage._appResume.addListener(_onAppResumed);
    MediaImage._recoveryEpoch.addListener(_onRecoverySignal);
  }

  @override
  void didUpdateWidget(covariant _RetryableCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.proxyFallbackUrl != widget.proxyFallbackUrl) {
      _resetAndReload(notify: false);
    }
  }

  void _onAppResumed() {
    if (mounted && _exhausted) {
      _resetAndReload(notify: true);
    }
  }

  void _onRecoverySignal() {
    if (!mounted) return;
    if (_exhausted || _retryTimer != null) {
      _resetAndReload(notify: true);
    }
  }

  void _resetAndReload({required bool notify}) {
    _retryTimer?.cancel();
    _retryTimer = null;
    if (notify) {
      _evictFailedEntry(_activeUrl, widget.decodeWidth);
      setState(() {
        _attempt = 0;
        _useProxyFallback = false;
        _exhausted = false;
      });
    } else {
      _attempt = 0;
      _useProxyFallback = false;
      _exhausted = false;
    }
  }

  @override
  void dispose() {
    MediaImage._recoveryEpoch.removeListener(_onRecoverySignal);
    MediaImage._appResume.removeListener(_onAppResumed);
    MediaImage._appResume.releaseIfEmpty();
    _retryTimer?.cancel();
    super.dispose();
  }

  void _scheduleRetry() {
    if (_retryTimer != null || _exhausted) return;
    final canRetryPhase = _attempt < _maxRetriesForPhase;
    final canFallbackProxy =
        !_useProxyFallback && widget.proxyFallbackUrl != null;

    if (!canRetryPhase && !canFallbackProxy) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_exhausted) {
          setState(() => _exhausted = true);
        }
      });
      return;
    }

    final delay = AppDurations.imageRetryBase * (1 << _attempt);
    final failedUrl = _activeUrl;
    final failedDecodeWidth = widget.decodeWidth;
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (!mounted) return;
      _evictFailedEntry(failedUrl, failedDecodeWidth);
      setState(() {
        if (canRetryPhase) {
          _attempt++;
        } else {
          _useProxyFallback = true;
          _attempt = 0;
        }
      });
    });
  }

  static void _evictFailedEntry(String url, int decodeWidth) {
    final cache = PaintingBinding.instance.imageCache;
    if (kIsWeb) {
      cache.evict(NetworkImage(url));
      return;
    }
    final baseProvider = CachedNetworkImageProvider(url);
    cache.evict(baseProvider);
    cache.evict(ResizeImage(baseProvider, width: decodeWidth));
    unawaited(CachedNetworkImage.evictFromCache(url));
  }

  @override
  Widget build(BuildContext context) {
    final url = _activeUrl;
    if (kIsWeb) {
      // On Flutter Web (especially iOS Safari CanvasKit), avoid ResizeImage
      // texture wrappers and rely on browser HTTP caching + gaplessPlayback.
      return Image.network(
        url,
        key: ValueKey('$url#$_useProxyFallback#$_attempt'),
        width: widget.width,
        height: widget.height,
        fit: BoxFit.cover,
        alignment: widget.alignment,
        color: widget.color,
        colorBlendMode: widget.colorBlendMode,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : widget.placeholder,
        errorBuilder: (_, _, _) {
          _scheduleRetry();
          return widget.fallback;
        },
      );
    }

    return CachedNetworkImage(
      key: ValueKey('$url#$_useProxyFallback#$_attempt'),
      imageUrl: url,
      width: widget.width,
      height: widget.height,
      fit: BoxFit.cover,
      alignment: widget.alignment,
      color: widget.color,
      colorBlendMode: widget.colorBlendMode,
      memCacheWidth: widget.decodeWidth,
      placeholder: (_, _) => widget.placeholder,
      errorWidget: (_, _, _) {
        _scheduleRetry();
        return widget.fallback;
      },
    );
  }
}
