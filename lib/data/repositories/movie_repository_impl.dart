import 'package:dio/dio.dart';

import '../../domain/models/tmdb_movie.dart';
import '../../domain/models/tmdb_movie_details.dart';
import '../../domain/repositories/movie_repository.dart';
import '../remote/tmdb_api_service.dart';

class _CacheEntry<T> {
  const _CacheEntry(this.value, this.expiresAt);
  final T value;
  final DateTime expiresAt;

  bool isFresh(DateTime now) => now.isBefore(expiresAt);
}

/// Caching + request-deduplicating repository backed by [TmdbApiService].
class MovieRepositoryImpl implements MovieRepository, CancellableMovieSearch {
  MovieRepositoryImpl(
    this._api, {
    Duration listTtl = const Duration(minutes: 2),
    Duration detailTtl = const Duration(minutes: 5),
    DateTime Function()? now,
  }) : _listTtl = listTtl,
       _detailTtl = detailTtl,
       _now = now ?? DateTime.now;

  static const int _maxDetailCache = 128;

  final TmdbApiService _api;
  final Duration _listTtl;
  final Duration _detailTtl;
  final DateTime Function() _now;

  final Map<String, _CacheEntry<List<TmdbMovie>>> _lists = {};
  final Map<String, Future<List<TmdbMovie>>> _listInFlight = {};
  final Map<int, _CacheEntry<TmdbMovieDetails>> _details = {};
  final Map<int, Future<TmdbMovieDetails>> _detailInFlight = {};

  @override
  Future<List<TmdbMovie>> getPopular() =>
      _cachedList('popular', _api.getPopular);

  @override
  Future<List<TmdbMovie>> getTopRated() =>
      _cachedList('topRated', _api.getTopRated);

  @override
  Future<List<TmdbMovie>> getTrending() =>
      _cachedList('trending', _api.getTrending);

  @override
  Future<TmdbMovieDetails> getDetails(int tmdbId) {
    final now = _now();
    final cached = _details[tmdbId];
    if (cached != null && cached.isFresh(now)) {
      return Future.value(cached.value);
    }
    return _detailInFlight.putIfAbsent(tmdbId, () async {
      try {
        final value = await _api.getMovieDetails(tmdbId);
        if (_details.length >= _maxDetailCache) {
          _details.remove(_details.keys.first);
        }
        _details[tmdbId] = _CacheEntry(value, _now().add(_detailTtl));
        return value;
      } finally {
        _removeInFlight(_detailInFlight, tmdbId);
      }
    });
  }

  @override
  Future<List<TmdbMovie>> search(String query) => _api.searchMovies(query);

  @override
  Future<List<TmdbMovie>> searchCancellable(
    String query, {
    SearchCancelToken? cancelToken,
  }) async {
    CancelToken? dioToken;
    if (cancelToken != null) {
      if (cancelToken.isCancelled) throw const SearchCancelledException();
      dioToken = CancelToken();
      cancelToken.addListener(() {
        if (!dioToken!.isCancelled) dioToken.cancel('superseded');
      });
    }
    try {
      return await _api.searchMovies(query, cancelToken: dioToken);
    } on DioException catch (error) {
      if (error.type == DioExceptionType.cancel) {
        throw const SearchCancelledException();
      }
      rethrow;
    }
  }

  Future<List<TmdbMovie>> _cachedList(
    String key,
    Future<List<TmdbMovie>> Function() fetch,
  ) {
    final now = _now();
    final cached = _lists[key];
    if (cached != null && cached.isFresh(now)) {
      return Future.value(cached.value);
    }
    return _listInFlight.putIfAbsent(key, () async {
      try {
        final value = List<TmdbMovie>.unmodifiable(await fetch());
        _lists[key] = _CacheEntry(value, _now().add(_listTtl));
        return value;
      } finally {
        _removeInFlight(_listInFlight, key);
      }
    });
  }

  static void _removeInFlight<K, V>(Map<K, V> map, K key) {
    map.remove(key);
  }
}
