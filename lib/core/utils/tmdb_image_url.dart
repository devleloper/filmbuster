/// Image widths the TMDB image server serves, named as in its URLs.
enum TmdbImageSize {
  w185(185),
  w300(300),
  w342(342),
  w500(500),
  w780(780),
  w1280(1280);

  const TmdbImageSize(this.width);

  final int width;
}

abstract final class TmdbImageUrl {
  static const String _base = 'https://image.tmdb.org/t/p';
  static String? _proxyBase;

  /// Configures an optional backend origin (`http(s)://host[:port]`) so TMDB
  /// images load same-origin via `/api/v1/tmdb/image/{size}/{file}` without
  /// cross-origin CanvasKit CORS failures or upstream CDN flakiness.
  static void setProxyBase(Uri? serverBase) {
    if (serverBase == null) {
      _proxyBase = null;
      return;
    }
    _proxyBase = serverBase.toString().replaceFirst(RegExp(r'/+$'), '');
  }

  // w500 is the largest poster the app asks for: bigger files cost far more
  // bandwidth than they add detail at the sizes posters are shown.
  static const List<TmdbImageSize> _posterSizes = [
    TmdbImageSize.w185,
    TmdbImageSize.w342,
    TmdbImageSize.w500,
  ];

  static const List<TmdbImageSize> _backdropSizes = [
    TmdbImageSize.w300,
    TmdbImageSize.w780,
    TmdbImageSize.w1280,
  ];

  /// Marks a bundled image: `asset:assets/demo/images/sintel-poster.webp`.
  static const String bundledPrefix = 'asset:';

  static bool isBundled(String? path) =>
      path != null && path.startsWith(bundledPrefix);

  /// The asset key of a bundled [path], or `null` for any other path.
  static String? bundledAsset(String? path) =>
      isBundled(path) ? path!.substring(bundledPrefix.length) : null;

  /// Primary CDN URL for a TMDB [path] (`image.tmdb.org` serves CORS headers
  /// directly from edge CDN with low latency and zero VPS load).
  static String? build(String? path, {required TmdbImageSize size}) {
    if (path == null || path.isEmpty || isBundled(path)) return null;
    if (!path.startsWith('/')) return path;
    return '$_base/${size.name}$path';
  }

  /// Same-origin backend proxy URL (`/api/v1/tmdb/image/{size}{path}`), used as
  /// an automatic fallback if `image.tmdb.org` is unreachable on a network.
  static String? buildProxy(String? path, {required TmdbImageSize size}) {
    if (path == null || path.isEmpty || isBundled(path)) return null;
    final proxy = _proxyBase;
    if (proxy == null || !path.startsWith('/')) return null;
    return '$proxy/api/v1/tmdb/image/${size.name}$path';
  }

  /// Alias for [build] retained for compatibility.
  static String? buildDirect(String? path, {required TmdbImageSize size}) =>
      build(path, size: size);

  /// The smallest poster size at least [pixelWidth] wide, or the largest
  /// one the app requests.
  static TmdbImageSize posterSizeFor(int pixelWidth) =>
      _smallestCovering(pixelWidth, _posterSizes);

  /// The same for a backdrop.
  static TmdbImageSize backdropSizeFor(int pixelWidth) =>
      _smallestCovering(pixelWidth, _backdropSizes);

  static TmdbImageSize _smallestCovering(
    int pixelWidth,
    List<TmdbImageSize> sizes,
  ) => sizes.firstWhere(
    (size) => size.width >= pixelWidth,
    orElse: () => sizes.last,
  );
}
