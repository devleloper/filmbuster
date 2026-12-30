import 'dart:async';

import 'package:dio/dio.dart';
import 'package:filmbuster/data/remote/tmdb_api_service.dart';
import 'package:filmbuster/data/repositories/movie_repository_impl.dart';
import 'package:filmbuster/domain/repositories/movie_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }
}

void main() {
  test(
    'searchCancellable maps guardApiCall cancel failure to SearchCancelledException',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
        );
      });
      final repo = MovieRepositoryImpl(TmdbApiService(dio));

      final token = SearchCancelToken();
      await expectLater(
        repo.searchCancellable('sintel', cancelToken: token),
        throwsA(isA<SearchCancelledException>()),
      );
    },
  );

  test('MovieRepositoryImpl scopes cached lists by active language code', () async {
    var activeLang = 'en';
    var calls = 0;
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    dio.httpClientAdapter = _StubAdapter((options) async {
      calls++;
      final lang = options.queryParameters['lang'] as String? ?? 'en';
      final title = lang == 'ru' ? 'Синтел' : 'Sintel';
      return ResponseBody.fromString(
        '{"page":1,"totalPages":1,"results":[{"id":45745,"title":"$title","posterPath":null,"backdropPath":null,"voteAverage":8.0,"releaseDate":"2010-09-27","overview":"desc","genreIds":[]}]}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final repo = MovieRepositoryImpl(
      TmdbApiService(dio, languageCode: () => activeLang),
    );

    final enMovies = await repo.getPopular();
    expect(enMovies.single.title, 'Sintel');
    expect(calls, 1);

    // Same language hits cache.
    await repo.getPopular();
    expect(calls, 1);

    // Switching language fetches fresh localized titles instead of stale cache.
    activeLang = 'ru';
    final ruMovies = await repo.getPopular();
    expect(ruMovies.single.title, 'Синтел');
    expect(calls, 2);
  });
}
