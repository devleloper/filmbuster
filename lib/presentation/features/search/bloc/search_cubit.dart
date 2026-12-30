import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/utils/text_similarity.dart';
import '../../../../domain/models/tmdb_movie.dart';
import '../../../../domain/repositories/app_preferences.dart';
import '../../../../domain/repositories/movie_repository.dart';
import '../../../../domain/services/query_normalizer.dart';
import '../../../theme/app_durations.dart';

part 'search_state.dart';

class SearchCubit extends Cubit<SearchState> {
  SearchCubit(
    this._movies, {
    AppPreferences? preferences,
    Duration debounce = AppDurations.searchDebounce,
  }) : _preferences = preferences,
       _debounce = debounce,
       super(const SearchInitial());

  static const _log = AppLogger('Search');
  static const _closeMatch = 80;

  final MovieRepository _movies;
  final AppPreferences? _preferences;
  final Duration _debounce;

  /// Bumped by every search, so a slow answer to an older query never
  /// replaces a newer one.
  int _generation = 0;

  Timer? _debounceTimer;
  SearchCancelToken? _activeCancel;
  List<TmdbMovie> _suggestions = const [];
  List<String> _history = const [];

  /// Suggestions and local search history are extra: when either cannot be
  /// loaded, the page still works cleanly.
  Future<void> loadSuggestions() async {
    await Future.wait([_loadPopularSuggestions(), _loadHistory()]);
    if (!isClosed && state is SearchInitial) _showSuggestions();
  }

  Future<void> _loadPopularSuggestions() async {
    try {
      _suggestions = await _movies.getPopular();
    } catch (error, stackTrace) {
      _log.error('Suggestions did not load', error, stackTrace);
    }
  }

  Future<void> _loadHistory() async {
    final prefs = _preferences;
    if (prefs is! SearchHistoryPreferences) return;
    try {
      _history = await (prefs as SearchHistoryPreferences).searchHistory();
    } catch (_) {
      // Ignore unavailable platform storage (e.g. headless widget tests).
    }
  }

  void _showSuggestions() =>
      emit(SearchInitial(suggestions: _suggestions, history: _history));

  /// Cancels any pending debounced search without changing the current results.
  void cancelPendingSearch() {
    _debounceTimer?.cancel();
  }

  /// Debounced live search triggered on text edits. Cancels pending debounce
  /// timers and in-flight HTTP calls when the user keeps typing.
  void onQueryChanged(String query) {
    _debounceTimer?.cancel();
    final trimmed = QueryNormalizer.normalize(query);
    if (trimmed.isEmpty) {
      _cancelInFlight();
      ++_generation;
      _showSuggestions();
      return;
    }
    if (trimmed.length < 2) return;
    _debounceTimer = Timer(_debounce, () {
      if (!isClosed) unawaited(search(trimmed, recordHistory: false));
    });
  }

  Future<void> search(String query, {bool recordHistory = true}) async {
    _debounceTimer?.cancel();
    _cancelInFlight();
    final trimmed = QueryNormalizer.normalize(query);
    final generation = ++_generation;

    if (trimmed.isEmpty) {
      _showSuggestions();
      return;
    }

    final cancelToken = SearchCancelToken();
    _activeCancel = cancelToken;

    final keepShowingResults =
        !recordHistory &&
        state is SearchSuccess &&
        (state as SearchSuccess).results.isNotEmpty;
    if (!keepShowingResults) {
      emit(const SearchLoading());
    }
    try {
      var effectiveQuery = trimmed;
      String? correctedQuery;
      var results = await _fetchQuery(trimmed, cancelToken);
      if (isClosed || generation != _generation) return;

      if (results.isEmpty) {
        for (final candidate in QueryNormalizer.fallbackQueries(trimmed)) {
          if (isClosed || generation != _generation) return;
          try {
            final fallback = await _fetchQuery(candidate, cancelToken);
            if (isClosed || generation != _generation) return;
            if (fallback.isNotEmpty) {
              results = fallback;
              effectiveQuery = candidate;
              correctedQuery = candidate;
              break;
            }
          } catch (_) {
            // Fallback queries are best-effort; never fail a valid empty answer.
            if (isClosed || generation != _generation) return;
          }
        }
      }

      if (recordHistory) {
        unawaited(_rememberQuery(correctedQuery ?? trimmed));
      }

      emit(
        SearchSuccess(
          _rankByRelevance(effectiveQuery, results),
          query: trimmed,
          correctedQuery: correctedQuery,
        ),
      );
    } on SearchCancelledException {
      return;
    } catch (error, stackTrace) {
      if (isClosed || generation != _generation) return;
      emit(SearchFailure(error.toAppFailure(stackTrace), query: trimmed));
    }
  }

  Future<List<TmdbMovie>> _fetchQuery(
    String query,
    SearchCancelToken cancelToken,
  ) {
    final movies = _movies;
    if (movies is CancellableMovieSearch) {
      return (movies as CancellableMovieSearch).searchCancellable(
        query,
        cancelToken: cancelToken,
      );
    }
    return movies.search(query);
  }

  Future<void> _rememberQuery(String query) async {
    final prefs = _preferences;
    if (prefs is! SearchHistoryPreferences) return;
    try {
      await (prefs as SearchHistoryPreferences).addSearchHistory(query);
      _history = await (prefs as SearchHistoryPreferences).searchHistory();
    } catch (_) {
      // Best-effort local persistence.
    }
  }

  Future<void> clearHistory() async {
    _history = const [];
    if (!isClosed && state is SearchInitial) _showSuggestions();
    final prefs = _preferences;
    if (prefs is! SearchHistoryPreferences) return;
    try {
      await (prefs as SearchHistoryPreferences).clearSearchHistory();
    } catch (_) {
      // Best-effort clear.
    }
  }

  Future<void> retry() async {
    if (state case SearchFailure(:final query)) await search(query);
  }

  void _cancelInFlight() {
    final token = _activeCancel;
    _activeCancel = null;
    if (token != null && !token.isCancelled) {
      token.cancel();
    }
  }

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    _cancelInFlight();
    return super.close();
  }

  /// Matching titles move to the front, deduplicated by movie id while keeping
  /// the repository's relevance/popularity order inside each group.
  static List<TmdbMovie> _rankByRelevance(
    String query,
    List<TmdbMovie> results,
  ) {
    final seen = <int>{};
    final unique = <TmdbMovie>[
      for (final movie in results)
        if (seen.add(movie.id)) movie,
    ];
    bool matches(TmdbMovie movie) =>
        containsAllTokens(query, movie.title) ||
        tokenSortSimilarity(query, movie.title) >= _closeMatch;
    return [
      ...unique.where(matches),
      ...unique.where((movie) => !matches(movie)),
    ];
  }
}
