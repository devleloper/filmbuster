import 'package:dio/dio.dart';

import '../../domain/models/json_parsing.dart';
import '../../domain/models/playback_session.dart';
import '../../domain/models/server_capabilities.dart';
import '../../domain/models/watch_providers.dart';
import 'api_guard.dart';

/// Client for Filmbuster API 1.3.0 Cinema endpoints (capabilities, watch
/// providers, and playback sessions).
class CinemaApiService {
  CinemaApiService(this._dio);

  final Dio _dio;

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
      final response = await _dio.post<dynamic>('/api/v1/playback', data: body);
      return PlaybackSession.fromJson(parseJsonObject(response.data));
    }, fallbackMessage: 'Could not start playback session.');
  }

  Future<void> deletePlaybackSession(String sessionId) {
    final encoded = Uri.encodeComponent(sessionId);
    return guardApiCall(() async {
      await _dio.delete<dynamic>('/api/v1/playback/$encoded');
    }, fallbackMessage: 'Could not close playback session.');
  }

  /// Warms up a candidate stream source (best-effort pre-buffering hint).
  Future<void> preparePlayback(String sourceId) {
    return guardApiCall(() async {
      await _dio.post<dynamic>(
        '/api/v1/playback/prepare',
        data: {'sourceId': sourceId},
      );
    }, fallbackMessage: 'Could not prepare playback source.');
  }
}
