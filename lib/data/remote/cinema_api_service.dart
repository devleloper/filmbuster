import 'package:dio/dio.dart';

import '../../domain/models/json_parsing.dart';
import '../../domain/models/movie_fact.dart';
import '../../domain/models/playback_session.dart';
import '../../domain/models/server_capabilities.dart';
import '../../domain/models/watch_providers.dart';
import 'api_guard.dart';
import 'generated/api_contract.g.dart';

/// Client for Filmbuster API 1.3.0 Cinema endpoints (capabilities, watch
/// providers, and playback sessions).
class CinemaApiService {
  CinemaApiService(this._dio);

  static const int _maxTrackedTokens = 64;

  final Dio _dio;
  final Map<String, String> _sessionTokens = <String, String>{};

  void _rememberSessionToken(String sessionId, String? rawToken) {
    final token = rawToken?.trim() ?? '';
    if (sessionId.isEmpty || token.isEmpty) return;
    if (_sessionTokens.length >= _maxTrackedTokens &&
        !_sessionTokens.containsKey(sessionId)) {
      _sessionTokens.remove(_sessionTokens.keys.first);
    }
    _sessionTokens[sessionId] = token;
  }

  Future<ServerCapabilities> getCapabilities() {
    return guardApiCall(() async {
      final response = await _dio.get<dynamic>('/api/v1/capabilities');
      return ServerCapabilities.fromJson(parseJsonObject(response.data));
    }, fallbackMessage: 'Could not read server capabilities.');
  }

  Future<WatchProviderResult> getWatchProviders(
    int tmdbId, {
    String region = 'US',
  }) {
    return guardApiCall(() async {
      final response = await _dio.get<dynamic>(
        '/api/v1/movies/$tmdbId/watch-providers',
        queryParameters: {'region': region},
      );
      return WatchProviderResult.fromJson(parseJsonObject(response.data));
    }, fallbackMessage: 'Could not load watch providers.');
  }

  Future<PlaybackSession> createPlaybackSession({
    required String sourceId,
    required PlaybackProfile profile,
    String? replaceSessionId,
    double? startAt,
    int? maxBitrate,
    String? audioTrackId,
    String? burnInSubtitleId,
  }) {
    return guardApiCall(() async {
      final body = <String, Object?>{
        'sourceId': sourceId,
        'profile': profile.wireValue,
        if (replaceSessionId != null) 'replaceSessionId': replaceSessionId,
        if (startAt != null) 'startAt': startAt,
        if (maxBitrate != null) 'maxBitrate': maxBitrate,
        if (audioTrackId != null) 'audioTrackId': audioTrackId,
        if (burnInSubtitleId != null) 'burnInSubtitleId': burnInSubtitleId,
      };
      final replaceToken = replaceSessionId == null
          ? null
          : _sessionTokens[replaceSessionId];
      final response = await _dio.post<dynamic>(
        '/api/v1/playback',
        data: body,
        // Allow enough time for initial source resolve + ffprobe + first HLS
        // segment without aborting healthy sessions at Dio's 15s default.
        options: Options(
          receiveTimeout: const Duration(seconds: 25),
          headers: replaceToken == null
              ? null
              : <String, Object?>{
                  GeneratedApiContract.playbackTokenHeader: replaceToken,
                },
        ),
      );
      final session = PlaybackSession.fromJson(parseJsonObject(response.data));
      if (replaceSessionId != null) {
        _sessionTokens.remove(replaceSessionId);
      }
      _rememberSessionToken(
        session.id,
        response.headers.value(GeneratedApiContract.playbackTokenHeader),
      );
      return session;
    }, fallbackMessage: 'Could not start playback session.');
  }

  Future<void> deletePlaybackSession(String sessionId) {
    final encoded = Uri.encodeComponent(sessionId);
    final token = _sessionTokens.remove(sessionId);
    return guardApiCall(() async {
      await _dio.delete<dynamic>(
        '/api/v1/playback/$encoded',
        options: token == null
            ? null
            : Options(
                headers: <String, Object?>{
                  GeneratedApiContract.playbackTokenHeader: token,
                },
              ),
      );
    }, fallbackMessage: 'Could not close playback session.');
  }

  /// Warms up a candidate stream source (best-effort pre-buffering hint).
  Future<void> preparePlayback(String sourceId, {PlaybackProfile? profile}) {
    return guardApiCall(() async {
      await _dio.post<dynamic>(
        '/api/v1/playback/prepare',
        data: <String, Object?>{
          'sourceId': sourceId,
          if (profile != null) 'profile': profile.wireValue,
        },
      );
    }, fallbackMessage: 'Could not prepare playback source.');
  }

  /// Fetches spoiler-free trivia and production facts for a movie.
  Future<List<MovieFact>> getMovieFacts(int tmdbId, {String? language}) {
    return guardApiCall(() async {
      final path = GeneratedApiContract.movieFactsPath.replaceFirst(
        '{tmdbId}',
        '$tmdbId',
      );
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: language == null || language.isEmpty
            ? null
            : <String, Object?>{'lang': language},
      );
      final json = parseJsonObject(response.data);
      final raw = json['facts'];
      if (raw is! List) return const <MovieFact>[];
      return [
        for (final item in raw)
          if (item is Map) MovieFact.fromJson(Map<String, Object?>.from(item)),
      ];
    }, fallbackMessage: 'Could not load movie facts.');
  }
}
