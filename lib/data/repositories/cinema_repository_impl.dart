import '../../domain/models/movie_fact.dart';
import '../../domain/models/playback_session.dart';
import '../../domain/models/server_capabilities.dart';
import '../../domain/models/watch_providers.dart';
import '../../domain/repositories/cinema_repository.dart';
import '../remote/cinema_api_service.dart';

class CinemaRepositoryImpl
    implements
        CinemaRepository,
        PlaybackPreparer,
        SessionReplacer,
        MovieFactsProvider {
  CinemaRepositoryImpl(this._api, this._prober);

  final CinemaApiService _api;
  final ServerProber _prober;

  @override
  Future<ServerProbeResult> probeServer(
    Uri baseUrl, {
    void Function(ServerProbeStep step, bool done)? onStep,
    ProbeCancellation? cancellation,
  }) => _prober.probe(baseUrl, onStep: onStep, cancellation: cancellation);

  @override
  Future<ServerCapabilities> getCapabilities() => _api.getCapabilities();

  @override
  Future<WatchProviderResult> getWatchProviders(
    int tmdbId, {
    String region = 'US',
  }) => _api.getWatchProviders(tmdbId, region: region);

  @override
  Future<PlaybackSession> createPlaybackSession({
    required String sourceId,
    required PlaybackProfile profile,
    double? startAt,
    int? maxBitrate,
    String? audioTrackId,
    String? burnInSubtitleId,
  }) => _api.createPlaybackSession(
    sourceId: sourceId,
    profile: profile,
    startAt: startAt,
    maxBitrate: maxBitrate,
    audioTrackId: audioTrackId,
    burnInSubtitleId: burnInSubtitleId,
  );

  @override
  Future<PlaybackSession> replacePlaybackSession({
    required String sourceId,
    required PlaybackProfile profile,
    String? replaceSessionId,
    double? startAt,
    int? maxBitrate,
    String? audioTrackId,
    String? burnInSubtitleId,
  }) => _api.createPlaybackSession(
    sourceId: sourceId,
    profile: profile,
    replaceSessionId: replaceSessionId,
    startAt: startAt,
    maxBitrate: maxBitrate,
    audioTrackId: audioTrackId,
    burnInSubtitleId: burnInSubtitleId,
  );

  @override
  Future<void> deletePlaybackSession(String sessionId) =>
      _api.deletePlaybackSession(sessionId);

  @override
  Future<void> preparePlayback(String sourceId, {PlaybackProfile? profile}) =>
      _api.preparePlayback(sourceId, profile: profile);

  @override
  Future<List<MovieFact>> getMovieFacts(int tmdbId, {String? language}) =>
      _api.getMovieFacts(tmdbId, language: language);
}
