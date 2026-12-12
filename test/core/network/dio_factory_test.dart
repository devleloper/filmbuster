import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:filmbuster/core/network/dio_factory.dart';
import 'package:flutter_test/flutter_test.dart';

class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options, int attempt)
  _handler;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    calls++;
    return _handler(options, calls);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(Object data, int statusCode) => ResponseBody.fromString(
  jsonEncode(data),
  statusCode,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  test('an unreachable backend fails within seconds, not minutes', () {
    final options = DioFactory.create(
      baseUrl: 'https://api.example.com',
    ).options;

    expect(
      options.connectTimeout,
      lessThanOrEqualTo(const Duration(seconds: 10)),
    );
    expect(
      options.receiveTimeout,
      lessThanOrEqualTo(const Duration(seconds: 20)),
    );
  });

  group('IdempotentGetRetryInterceptor', () {
    test('retries transient 502/503/504 GET responses with exponential backoff '
        'up to maxRetries', () async {
      final delays = <Duration>[];
      final adapter = _ScriptedAdapter((options, attempt) async {
        if (attempt == 1) return _jsonBody({'status': 502}, 502);
        if (attempt == 2) return _jsonBody({'status': 503}, 503);
        return _jsonBody({'ok': true}, 200);
      });

      final dio = DioFactory.create(
        baseUrl: 'https://api.example.com',
        retryBaseDelay: const Duration(milliseconds: 100),
        retryDelay: (delay) async => delays.add(delay),
        httpClientAdapter: adapter,
      );

      final response = await dio.get<dynamic>('/api/v1/tmdb/discover/popular');
      expect(response.statusCode, 200);
      expect(adapter.calls, 3);
      expect(delays, const [
        Duration(milliseconds: 100),
        Duration(milliseconds: 200),
      ]);
    });

    test('retries GET on connectionError and stops after maxRetries', () async {
      final adapter = _ScriptedAdapter((options, _) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      });

      final dio = DioFactory.create(
        baseUrl: 'https://api.example.com',
        maxRetries: 2,
        retryBaseDelay: Duration.zero,
        httpClientAdapter: adapter,
      );

      await expectLater(
        () => dio.get<dynamic>('/api/v1/healthz'),
        throwsA(isA<DioException>()),
      );
      expect(adapter.calls, 3);
    });

    test('does not retry non-idempotent POST or DELETE requests', () async {
      final adapter = _ScriptedAdapter(
        (options, _) async => _jsonBody({'status': 503}, 503),
      );
      final dio = DioFactory.create(
        baseUrl: 'https://api.example.com',
        retryBaseDelay: Duration.zero,
        httpClientAdapter: adapter,
      );

      await expectLater(
        () => dio.post<dynamic>('/api/v1/playback', data: {'sourceId': 'a.1'}),
        throwsA(isA<DioException>()),
      );
      expect(adapter.calls, 1);

      await expectLater(
        () => dio.delete<dynamic>('/api/v1/playback/session123'),
        throwsA(isA<DioException>()),
      );
      expect(adapter.calls, 2);
    });

    test('does not retry 4xx, 500, or cancelled GET requests', () async {
      for (final status in [400, 403, 404, 429, 500]) {
        final adapter = _ScriptedAdapter(
          (options, _) async => _jsonBody({'status': status}, status),
        );
        final dio = DioFactory.create(
          baseUrl: 'https://api.example.com',
          retryBaseDelay: Duration.zero,
          httpClientAdapter: adapter,
        );

        await expectLater(
          () => dio.get<dynamic>('/api/v1/test'),
          throwsA(isA<DioException>()),
        );
        expect(adapter.calls, 1, reason: 'status $status should not retry');
      }

      final cancelAdapter = _ScriptedAdapter((options, _) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
        );
      });
      final cancelDio = DioFactory.create(
        baseUrl: 'https://api.example.com',
        retryBaseDelay: Duration.zero,
        httpClientAdapter: cancelAdapter,
      );
      await expectLater(
        () => cancelDio.get<dynamic>('/api/v1/test'),
        throwsA(isA<DioException>()),
      );
      expect(cancelAdapter.calls, 1);
    });

    test('skips retries when skipRetry extra flag is set', () async {
      final adapter = _ScriptedAdapter(
        (options, _) async => _jsonBody({'status': 503}, 503),
      );
      final dio = DioFactory.create(
        baseUrl: 'https://api.example.com',
        retryBaseDelay: Duration.zero,
        httpClientAdapter: adapter,
      );

      await expectLater(
        () => dio.get<dynamic>(
          '/api/v1/healthz',
          options: Options(
            extra: const {IdempotentGetRetryInterceptor.skipRetryKey: true},
          ),
        ),
        throwsA(isA<DioException>()),
      );
      expect(adapter.calls, 1);
    });
  });
}
