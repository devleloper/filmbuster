import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:filmbuster/data/remote/cinema_api_service.dart';
import 'package:filmbuster/data/remote/generated/api_contract.g.dart';
import 'package:filmbuster/domain/models/movie_fact.dart';
import 'package:filmbuster/domain/models/playback_session.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this._handler);

  final ResponseBody Function(RequestOptions options) _handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(
  Map<String, Object?> body, {
  int status = 200,
  Map<String, List<String>>? extraHeaders,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      ...?extraHeaders,
    },
  );
}

void main() {
  test(
    'CinemaApiService stores X-Playback-Token and forwards it on replaceSessionId and delete',
    () async {
      var callIndex = 0;
      final adapter = _RecordingAdapter((options) {
        callIndex++;
        if (options.method == 'POST' && options.path == '/api/v1/playback') {
          final id = callIndex == 1 ? 'pb_session_01' : 'pb_session_02';
          final token = callIndex == 1
              ? 'hmac_token_for_session_01'
              : 'hmac_token_for_session_02';
          return _jsonResponse(
            {
              'id': id,
              'sourceId': 'openmovies.sintel-1080',
              'mode': 'direct',
              'delivery': 'progressive',
              'directUrl': 'https://cinema.example.org/api/v1/stream/s1',
              'hlsUrl': null,
              'mimeType': 'video/mp4',
              'subtitles': const <Object>[],
              'audioTracks': const <Object>[],
              'expiresAt': '2026-12-31T00:00:00Z',
            },
            extraHeaders: {
              GeneratedApiContract.playbackTokenHeader: [token],
            },
          );
        }
        return ResponseBody.fromString('', 204);
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://cinema.example.org'))
        ..httpClientAdapter = adapter;
      final service = CinemaApiService(dio);

      // 1. Initial playback start receives X-Playback-Token #1.
      final s1 = await service.createPlaybackSession(
        sourceId: 'openmovies.sintel-1080',
        profile: PlaybackProfile.nativeMpv,
      );
      expect(s1.id, 'pb_session_01');
      expect(
        adapter.requests[0].headers[GeneratedApiContract.playbackTokenHeader],
        isNull,
      );

      // 2. Seek / replaceSessionId forwards token #1 and receives token #2.
      final s2 = await service.createPlaybackSession(
        sourceId: 'openmovies.sintel-1080',
        profile: PlaybackProfile.nativeMpv,
        replaceSessionId: s1.id,
        startAt: 120,
      );
      expect(s2.id, 'pb_session_02');
      expect(
        adapter.requests[1].headers[GeneratedApiContract.playbackTokenHeader],
        'hmac_token_for_session_01',
      );

      // 3. Delete forwards token #2 and removes it from local cache.
      await service.deletePlaybackSession(s2.id);
      expect(
        adapter.requests[2].headers[GeneratedApiContract.playbackTokenHeader],
        'hmac_token_for_session_02',
      );
    },
  );

  test(
    'CinemaApiService.getMovieFacts calls /api/v1/movies/{id}/facts and parses facts',
    () async {
      final adapter = _RecordingAdapter((options) {
        return _jsonResponse({
          'tmdbId': 603,
          'language': 'ru-RU',
          'facts': [
            {
              'text':
                  'Для съёмок использовали инновационную камеру bullet-time.',
              'source': 'kinopoisk',
            },
            {
              'text': 'Filmed in Sydney, Australia for budget efficiency.',
              'source': 'wikipedia',
            },
          ],
        });
      });

      final dio = Dio(BaseOptions(baseUrl: 'https://cinema.example.org'))
        ..httpClientAdapter = adapter;
      final service = CinemaApiService(dio);

      final facts = await service.getMovieFacts(603, language: 'ru-RU');
      expect(adapter.requests.single.path, '/api/v1/movies/603/facts');
      expect(adapter.requests.single.queryParameters['lang'], 'ru-RU');
      expect(facts, const [
        MovieFact(
          text: 'Для съёмок использовали инновационную камеру bullet-time.',
          source: 'kinopoisk',
        ),
        MovieFact(
          text: 'Filmed in Sydney, Australia for budget efficiency.',
          source: 'wikipedia',
        ),
      ]);
    },
  );
}
