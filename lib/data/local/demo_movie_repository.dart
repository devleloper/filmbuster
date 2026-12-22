import '../../core/error/app_failure.dart';
import '../../core/utils/text_similarity.dart';
import '../../domain/models/tmdb_movie.dart';
import '../../domain/models/tmdb_movie_details.dart';
import '../../domain/repositories/movie_repository.dart';
import 'bundled_catalog.dart';
import 'catalog_contents.dart';

/// Rails are orderings of the same bundled titles: popular is the curated
/// order, top rated is newest first, trending is the showcase order.
class DemoMovieRepository implements MovieRepository {
  /// [languageCode] is asked on every read, so films loaded after a language
  /// change have texts in the new language.
  const DemoMovieRepository(
    this._catalog, {
    String Function() languageCode = _english,
  }) : _languageCode = languageCode;

  static const int _fuzzyMatchThreshold = 60;

  final BundledCatalog _catalog;
  final String Function() _languageCode;

  static String _english() => 'en';

  @override
  Future<List<TmdbMovie>> getPopular() =>
      _summaries((catalog) => catalog.order);

  @override
  Future<List<TmdbMovie>> getTopRated() async {
    final movies = await getPopular();
    return movies..sort((a, b) {
      final byYear = (b.releaseYear ?? 0).compareTo(a.releaseYear ?? 0);
      return byYear != 0 ? byYear : a.title.compareTo(b.title);
    });
  }

  @override
  Future<List<TmdbMovie>> getTrending() =>
      _summaries((catalog) => catalog.showcase);

  /// Six films are no ground for recommendations, and trailers need TMDB, so
  /// both stay empty.
  @override
  Future<TmdbMovieDetails> getDetails(int tmdbId) async {
    final details = (await _catalog.load()).movie(
      tmdbId,
      languageCode: _languageCode(),
    );
    if (details == null) {
      throw const NotFoundFailure(message: NotFoundFailure.movieMessage);
    }
    return details;
  }

  /// Unranked: the caller orders the results.
  @override
  Future<List<TmdbMovie>> search(String query) async {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const [];
    final movies = await getPopular();
    return [
      for (final movie in movies)
        if (_matchesTitle(movie.title, needle)) movie,
    ];
  }

  static bool _matchesTitle(String title, String needle) =>
      title.toLowerCase().contains(needle) ||
      tokenSortSimilarity(needle, title) >= _fuzzyMatchThreshold;

  Future<List<TmdbMovie>> _summaries(
    List<int> Function(CatalogContents catalog) idsOf,
  ) async {
    final catalog = await _catalog.load();
    final languageCode = _languageCode();
    return [
      for (final id in idsOf(catalog))
        catalog.movie(id, languageCode: languageCode)!.toSummary(),
    ];
  }
}
