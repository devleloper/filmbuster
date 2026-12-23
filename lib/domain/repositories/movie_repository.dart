import '../models/tmdb_movie.dart';
import '../models/tmdb_movie_details.dart';

/// Pure domain cancellation handle for superseding in-flight searches without
/// leaking HTTP client types across architectural layers.
class SearchCancelToken {
  bool _cancelled = false;
  final List<void Function()> _listeners = [];

  bool get isCancelled => _cancelled;

  void addListener(void Function() listener) {
    if (_cancelled) {
      listener();
    } else {
      _listeners.add(listener);
    }
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final listener in List<void Function()>.of(_listeners)) {
      listener();
    }
    _listeners.clear();
  }
}

/// Thrown by [CancellableMovieSearch] when an in-flight search is superseded.
class SearchCancelledException implements Exception {
  const SearchCancelledException();
}

abstract interface class MovieRepository {
  Future<List<TmdbMovie>> getPopular();

  Future<List<TmdbMovie>> getTopRated();

  Future<List<TmdbMovie>> getTrending();

  Future<TmdbMovieDetails> getDetails(int tmdbId);

  Future<List<TmdbMovie>> search(String query);
}

/// Optional cancellable search capability (Interface Segregation).
abstract interface class CancellableMovieSearch {
  Future<List<TmdbMovie>> searchCancellable(
    String query, {
    SearchCancelToken? cancelToken,
  });
}
