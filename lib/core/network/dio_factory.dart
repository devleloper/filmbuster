import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../logging/app_logger.dart';
import 'failure_mapper.dart';

typedef RetryDelay = Future<void> Function(Duration delay);

abstract final class DioFactory {
  static const _connectTimeout = Duration(seconds: 8);

  /// Long enough for the backend, which gives up on TMDB after 8 seconds.
  static const _receiveTimeout = Duration(seconds: 15);

  static const int defaultMaxRetries = 2;
  static const Duration defaultRetryBaseDelay = Duration(milliseconds: 250);

  static Dio create({
    required String baseUrl,
    int maxRetries = defaultMaxRetries,
    Duration retryBaseDelay = defaultRetryBaseDelay,
    RetryDelay retryDelay = Future<void>.delayed,
    HttpClientAdapter? httpClientAdapter,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: _connectTimeout,
        receiveTimeout: _receiveTimeout,
      ),
    );
    if (httpClientAdapter != null) {
      dio.httpClientAdapter = httpClientAdapter;
    }
    dio.interceptors.add(RequestCorrelationInterceptor());
    if (maxRetries > 0) {
      dio.interceptors.add(
        IdempotentGetRetryInterceptor(
          dio: dio,
          maxRetries: maxRetries,
          baseDelay: retryBaseDelay,
          sleep: retryDelay,
        ),
      );
    }
    if (AppConfig.debugLoggingEnabled) {
      dio.interceptors.add(_DebugLogInterceptor());
    }
    return dio;
  }
}

/// Retries idempotent `GET` requests up to [maxRetries] times with exponential
/// backoff on transient network errors, timeouts, and 502/503/504 responses.
class IdempotentGetRetryInterceptor extends Interceptor {
  IdempotentGetRetryInterceptor({
    required this.dio,
    this.maxRetries = DioFactory.defaultMaxRetries,
    this.baseDelay = DioFactory.defaultRetryBaseDelay,
    this.sleep = Future<void>.delayed,
  });

  static const String skipRetryKey = 'skipRetry';
  static const String _attemptKey = 'retryAttempt';
  static const Set<int> _retryableStatuses = {502, 503, 504};
  static const Duration maxRetryDelay = FailureMapper.maxRetryAfter;

  final Dio dio;
  final int maxRetries;
  final Duration baseDelay;
  final RetryDelay sleep;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[_attemptKey] as int?) ?? 0;

    if (!_shouldRetry(err, options, attempt)) {
      handler.next(err);
      return;
    }

    final nextAttempt = attempt + 1;
    final rawDelay = err.response?.statusCode == 503
        ? (FailureMapper.parseRetryAfter(err.response?.headers) ??
              baseDelay * (1 << attempt))
        : baseDelay * (1 << attempt);
    final delay = rawDelay > maxRetryDelay ? maxRetryDelay : rawDelay;
    if (delay > Duration.zero) {
      await sleep(delay);
    }
    if (options.cancelToken?.isCancelled ?? false) {
      handler.next(err);
      return;
    }

    options.extra[_attemptKey] = nextAttempt;
    try {
      final response = await dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  bool _shouldRetry(DioException err, RequestOptions options, int attempt) {
    if (attempt >= maxRetries) return false;
    if (options.method.toUpperCase() != 'GET') return false;
    if (options.extra[skipRetryKey] == true) return false;
    if (options.cancelToken?.isCancelled ?? false) return false;

    return switch (err.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError => true,
      DioExceptionType.badResponse => _retryableStatuses.contains(
        err.response?.statusCode,
      ),
      DioExceptionType.badCertificate ||
      DioExceptionType.cancel ||
      DioExceptionType.transformTimeout ||
      DioExceptionType.unknown => false,
    };
  }
}

/// Attaches an opaque, PII-free `X-Request-Id` header to every outgoing API
/// call so client requests correlate cleanly with backend logs and problem
/// responses.
class RequestCorrelationInterceptor extends Interceptor {
  static final Random _random = Random.secure();

  static const String headerName = 'X-Request-Id';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final existing = options.headers[headerName];
    if (existing == null || existing.toString().trim().isEmpty) {
      options.headers[headerName] = generateRequestId();
    }
    handler.next(options);
  }

  @visibleForTesting
  static String generateRequestId() {
    final buffer = StringBuffer('fb-');
    for (var i = 0; i < 8; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}

class _DebugLogInterceptor extends Interceptor {
  static const _log = AppLogger('Http');

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _log.debug('${options.method} ${_redactedUri(options)}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _log.debug(
      '${response.statusCode} ${_redactedUri(response.requestOptions)}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final status = err.response?.statusCode;
    _log.error(
      '${err.type.name} ${_redactedUri(err.requestOptions)}'
      '${status == null ? '' : ' ($status)'}',
    );
    handler.next(err);
  }

  static String _redactedUri(RequestOptions options) =>
      AppLogger.redactUrl(options.uri.toString());
}
