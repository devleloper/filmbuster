/// Maps legal streaming/rental/purchase providers to official bundled App Store
/// icons and direct official store movie URLs (never linking to TMDB).
abstract final class WatchProviderCatalog {
  static const Map<int, String> _slugById = {
    2: 'apple_tv',
    3: 'google_tv',
    7: 'fandango_home',
    8: 'netflix',
    9: 'prime_video',
    10: 'prime_video',
    11: 'mubi',
    15: 'hulu',
    34: 'mgm_plus',
    35: 'rakuten_tv',
    43: 'starz',
    73: 'tubi',
    113: 'ivi',
    114: 'amediateka',
    115: 'kinopoisk',
    119: 'prime_video',
    192: 'youtube',
    235: 'youtube',
    283: 'crunchyroll',
    300: 'pluto_tv',
    337: 'disney_plus',
    350: 'apple_tv',
    384: 'max',
    386: 'peacock',
    387: 'peacock',
    501: 'wink',
    521: 'start',
    531: 'paramount_plus',
    538: 'plex',
    557: 'kion',
    582: 'paramount_plus',
    613: 'prime_video',
    1796: 'netflix',
    1853: 'paramount_plus',
    1899: 'max',
  };

  /// Returns the bundled official App Store PNG asset path for a provider,
  /// or null if the provider should fall back to TMDB's logoPath.
  static String? assetFor(int providerId, String name) {
    if (_slugById[providerId] case final slug?) {
      return 'assets/providers/$slug.png';
    }
    final low = name.toLowerCase().trim();
    final slug = switch (low) {
      final s when s.contains('apple tv') || s.contains('itunes') => 'apple_tv',
      final s when s.contains('netflix') => 'netflix',
      final s when s.contains('amazon') || s.contains('prime video') =>
        'prime_video',
      final s when s.contains('disney') => 'disney_plus',
      'max' || 'hbo max' => 'max',
      final s when s.contains('hbo max') => 'max',
      final s when s.contains('youtube') => 'youtube',
      final s when s.contains('google play') || s.contains('google tv') =>
        'google_tv',
      final s when s.contains('hulu') => 'hulu',
      final s when s.contains('paramount') => 'paramount_plus',
      final s when s.contains('peacock') => 'peacock',
      final s when s.contains('fandango') || s.contains('vudu') =>
        'fandango_home',
      final s when s.contains('crunchyroll') => 'crunchyroll',
      final s when s.contains('mubi') => 'mubi',
      final s when s.contains('plex') => 'plex',
      final s when s.contains('tubi') => 'tubi',
      final s when s.contains('pluto') => 'pluto_tv',
      final s when s.contains('rakuten') => 'rakuten_tv',
      final s when s.contains('starz') => 'starz',
      final s when s.contains('mgm') => 'mgm_plus',
      final s when s.contains('kinopoisk') || s.contains('кинопоиск') =>
        'kinopoisk',
      final s when s == 'ivi' || s.contains('иви') => 'ivi',
      final s when s.contains('wink') => 'wink',
      final s when s == 'start' => 'start',
      final s when s.contains('kion') || s.contains('кион') => 'kion',
      final s when s.contains('amediateka') || s.contains('амедиатека') =>
        'amediateka',
      _ => null,
    };
    return slug == null ? null : 'assets/providers/$slug.png';
  }

  /// Resolves a direct official store URL for [movieTitle] on this provider.
  /// Never returns a `themoviedb.org` link.
  static Uri resolveStoreUrl({
    required int providerId,
    required String providerName,
    required String movieTitle,
    Uri? backendUrl,
  }) {
    if (backendUrl != null && !backendUrl.host.contains('themoviedb.org')) {
      return backendUrl;
    }
    final q = Uri.encodeQueryComponent(movieTitle.trim());
    final p = Uri.encodeComponent(movieTitle.trim());
    final raw = switch (providerId) {
      2 || 350 => 'https://tv.apple.com/search?term=$q',
      8 || 1796 => 'https://www.netflix.com/search?q=$q',
      9 || 10 || 119 || 613 => 'https://www.amazon.com/s?k=$q&i=instant-video',
      337 => 'https://www.disneyplus.com/search?q=$q',
      384 || 1899 => 'https://play.max.com/search?q=$q',
      192 ||
      235 => 'https://www.youtube.com/results?search_query=$q+full+movie',
      3 => 'https://play.google.com/store/search?q=$q&c=movies',
      15 => 'https://www.hulu.com/search?q=$q',
      531 || 582 || 1853 => 'https://www.paramountplus.com/search/?query=$q',
      386 || 387 => 'https://www.peacocktv.com/watch/search?q=$q',
      7 => 'https://www.vudu.com/content/movies/search?searchString=$q',
      68 => 'https://www.microsoft.com/en-us/search/shop/movies?q=$q',
      35 => 'https://rakuten.tv/search?q=$q',
      283 => 'https://www.crunchyroll.com/search?q=$q',
      11 => 'https://mubi.com/en/search/films?query=$q',
      538 => 'https://watch.plex.tv/search?q=$q',
      73 => 'https://tubitv.com/search/$p',
      300 => 'https://pluto.tv/search/details/movies/$p',
      43 => 'https://www.starz.com/us/en/search?q=$q',
      34 => 'https://www.mgmplus.com/search?q=$q',
      115 => 'https://www.kinopoisk.ru/index.php?kp_query=$q',
      105 => 'https://okko.tv/search/$p',
      113 => 'https://www.ivi.ru/search/?q=$q',
      501 => 'https://wink.ru/search?q=$q',
      521 => 'https://start.ru/search?q=$q',
      557 => 'https://kion.ru/search?q=$q',
      552 => 'https://premier.one/search?query=$q',
      114 => 'https://www.amediateka.ru/search?q=$q',
      _ => _fallbackByName(providerName, q, p),
    };
    return Uri.parse(raw);
  }

  static String _fallbackByName(String name, String q, String p) {
    final low = name.toLowerCase().trim();
    if (low.contains('apple tv') || low.contains('itunes')) {
      return 'https://tv.apple.com/search?term=$q';
    }
    if (low.contains('netflix')) return 'https://www.netflix.com/search?q=$q';
    if (low.contains('amazon') || low.contains('prime video')) {
      return 'https://www.amazon.com/s?k=$q&i=instant-video';
    }
    if (low.contains('disney')) return 'https://www.disneyplus.com/search?q=$q';
    if (low == 'max' || low.contains('hbo max')) {
      return 'https://play.max.com/search?q=$q';
    }
    if (low.contains('youtube')) {
      return 'https://www.youtube.com/results?search_query=$q+full+movie';
    }
    if (low.contains('google play') || low.contains('google tv')) {
      return 'https://play.google.com/store/search?q=$q&c=movies';
    }
    if (low.contains('hulu')) return 'https://www.hulu.com/search?q=$q';
    if (low.contains('paramount')) {
      return 'https://www.paramountplus.com/search/?query=$q';
    }
    if (low.contains('peacock')) {
      return 'https://www.peacocktv.com/watch/search?q=$q';
    }
    if (low.contains('fandango') || low.contains('vudu')) {
      return 'https://www.vudu.com/content/movies/search?searchString=$q';
    }
    if (low.contains('kinopoisk') || low.contains('кинопоиск')) {
      return 'https://www.kinopoisk.ru/index.php?kp_query=$q';
    }
    if (low.contains('okko')) return 'https://okko.tv/search/$p';
    if (low == 'ivi' || low.contains('иви')) {
      return 'https://www.ivi.ru/search/?q=$q';
    }
    if (low.contains('wink')) return 'https://wink.ru/search?q=$q';
    if (low == 'start') return 'https://start.ru/search?q=$q';
    if (low.contains('kion') || low.contains('кион')) {
      return 'https://kion.ru/search?q=$q';
    }
    if (low.contains('premier')) return 'https://premier.one/search?query=$q';
    if (low.contains('amediateka') || low.contains('амедиатека')) {
      return 'https://www.amediateka.ru/search?q=$q';
    }
    final search = Uri.encodeQueryComponent('$name watch'.trim());
    return 'https://www.google.com/search?q=$q+$search';
  }
}
