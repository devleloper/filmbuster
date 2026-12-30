import 'package:dio/dio.dart';

import '../../core/error/app_failure.dart';
import '../../domain/models/json_parsing.dart';
import '../../domain/models/title_artwork.dart';
import '../../domain/models/tmdb_movie.dart';
import '../../domain/models/tmdb_movie_details.dart';
import '../../domain/models/tmdb_person_details.dart';
import 'api_guard.dart';

/// TMDB metadata, read through the backend proxy.
class TmdbApiService {
  TmdbApiService(this._dio, {String Function()? languageCode})
    : _languageCode = languageCode;

  final Dio _dio;
  final String Function()? _languageCode;

  /// Current active language tag used to scope upstream responses and caches.
  String get currentLanguageCode => _languageCode?.call() ?? '';

  Map<String, dynamic>? _withLanguage([Map<String, dynamic>? extra]) {
    final code = _languageCode?.call();
    if (code == null || code.isEmpty) return extra;
    return {...?extra, 'lang': code};
  }

  Future<List<TmdbMovie>> searchMovies(
    String query, {
    CancelToken? cancelToken,
  }) => _get(
    '/api/v1/tmdb/search',
    queryParameters: {'q': query},
    cancelToken: cancelToken,
    decode: _movies,
    fallbackMessage: 'Search failed. Please try again.',
  );

  Future<TmdbMovieDetails> getMovieDetails(int tmdbId) => _get(
    '/api/v1/tmdb/movie/$tmdbId',
    decode: (data) => TmdbMovieDetails.fromJson(parseJsonObject(data)),
    notFoundMessage: NotFoundFailure.movieMessage,
    fallbackMessage: 'Could not load movie details.',
  );

  /// Fetches localized transparent Title Artwork (Clear Logo) for [tmdbId].
  /// Returns `null` cleanly when absent or unsupported by an older server.
  Future<TitleArtwork?> getMovieArtwork(int tmdbId) async {
    try {
      final response = await _dio.get<dynamic>(
        '/api/v1/movies/$tmdbId/artwork',
        queryParameters: _withLanguage(),
      );
      final obj = parseJsonObject(response.data);
      final raw = obj['titleLogo'];
      if (raw is Map<String, dynamic>) {
        return TitleArtwork.fromJson(raw);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<TmdbPersonDetails> getPersonDetails(int personId) => _get(
    '/api/v1/tmdb/person/$personId',
    decode: (data) => TmdbPersonDetails.fromJson(parseJsonObject(data)),
    notFoundMessage: NotFoundFailure.personMessage,
    fallbackMessage: 'Could not load person details.',
  );

  Future<List<TmdbMovie>> getPersonMovies(int personId) => _get(
    '/api/v1/tmdb/person/$personId/movies',
    decode: _movies,
    notFoundMessage: NotFoundFailure.personMessage,
    fallbackMessage: 'Could not load filmography.',
  );

  Future<List<TmdbMovie>> getPopular() =>
      _getMovieList('/api/v1/tmdb/discover/popular');

  Future<List<TmdbMovie>> getTopRated() =>
      _getMovieList('/api/v1/tmdb/discover/top-rated');

  Future<List<TmdbMovie>> getTrending() =>
      _getMovieList('/api/v1/tmdb/trending/day');

  Future<List<TmdbMovie>> _getMovieList(String path) =>
      _get(path, decode: _movies, fallbackMessage: 'Could not load movies.');

  Future<T> _get<T>(
    String path, {
    required T Function(Object? data) decode,
    required String fallbackMessage,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    String? notFoundMessage,
  }) {
    return guardApiCall(
      () async {
        final response = await _dio.get<dynamic>(
          path,
          queryParameters: _withLanguage(queryParameters),
          cancelToken: cancelToken,
        );
        return decode(response.data);
      },
      statusMessages: {404: ?notFoundMessage},
      fallbackMessage: fallbackMessage,
    );
  }

  static List<TmdbMovie> _movies(Object? data) =>
      parseJsonList(parseJsonObject(data)['results'], TmdbMovie.fromJson);
}
