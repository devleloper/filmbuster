import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/core/router/route_args.dart';
import 'package:filmbuster/domain/models/content_license.dart';
import 'package:filmbuster/domain/models/movie_source.dart';
import 'package:filmbuster/domain/models/playback_session.dart';
import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/domain/models/server_capabilities.dart';
import 'package:filmbuster/domain/models/tmdb_movie_details.dart';
import 'package:filmbuster/domain/models/watch_providers.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:filmbuster/domain/repositories/movie_repository.dart';
import 'package:filmbuster/domain/repositories/movie_sources_repository.dart';
import 'package:filmbuster/presentation/features/detail/bloc/detail_cubit.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_bloc.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_event.dart';
import 'package:filmbuster/presentation/features/player/models/playback_status.dart';
import 'package:filmbuster/presentation/features/player/models/player_timings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fake_playback_engine.dart';

class _FakeCinemaRepo implements CinemaRepository, PlaybackPreparer {
  final List<String> preparedSourceIds = [];
  final List<String> requestedSessionSourceIds = [];
  final Set<String> failingSourceIds;

  _FakeCinemaRepo({this.failingSourceIds = const {}});

  @override
  Future<void> preparePlayback(
    String sourceId, {
    PlaybackProfile? profile,
  }) async {
    preparedSourceIds.add(sourceId);
  }

  @override
  Future<PlaybackSession> createPlaybackSession({
    required String sourceId,
    required PlaybackProfile profile,
    double? startAt,
    int? maxBitrate,
    String? audioTrackId,
    String? burnInSubtitleId,
  }) async {
    requestedSessionSourceIds.add(sourceId);
    if (failingSourceIds.contains(sourceId)) {
      throw const ServerFailure(message: 'source unavailable');
    }
    return PlaybackSession(
      id: 'pb_$sourceId',
      sourceId: sourceId,
      mode: PlaybackMode.direct,
      delivery: SourceDelivery.progressive,
      directUrl: Uri.parse('http://127.0.0.1:8080/api/v1/stream/$sourceId'),
      expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );
  }

  @override
  Future<void> deletePlaybackSession(String sessionId) async {}

  @override
  Future<ServerCapabilities> getCapabilities() => throw UnimplementedError();

  @override
  Future<WatchProviderResult> getWatchProviders(
    int tmdbId, {
    String region = 'US',
  }) => throw UnimplementedError();

  @override
  Future<ServerProbeResult> probeServer(
    Uri baseUrl, {
    void Function(ServerProbeStep step, bool done)? onStep,
    ProbeCancellation? cancellation,
  }) => throw UnimplementedError();
}

class _MockMovies extends Mock implements MovieRepository {}

class _MockSources extends Mock implements MovieSourcesRepository {}

void main() {
  test('DetailCubit pre-buffers top-ranked server stream source', () async {
    final movies = _MockMovies();
    final sources = _MockSources();
    final cinema = _FakeCinemaRepo();

    when(() => movies.getDetails(497)).thenAnswer(
      (_) async => const TmdbMovieDetails(
        id: 497,
        title: 'The Green Mile',
        voteAverage: 8.5,
      ),
    );
    when(() => sources.getSources(497)).thenAnswer(
      (_) async => MovieSourceList(
        results: [
          MovieSource(
            id: 'server.low',
            providerName: 'MediaServer',
            kind: SourceKind.stream,
            url: Uri.parse('http://127.0.0.1:8080/api/v1/stream/server.low'),
            quality: '720p',
            mimeType: 'application/vnd.apple.mpegurl',
            license: const ContentLicense(
              spdxId: 'LicenseRef-PublicDomain',
              name: 'Public Domain',
            ),
            attribution: 'Personal Library',
            score: 40,
          ),
          MovieSource(
            id: 'server.best',
            providerName: 'MediaServer',
            kind: SourceKind.stream,
            url: Uri.parse('http://127.0.0.1:8080/api/v1/stream/server.best'),
            quality: '1080p',
            mimeType: 'application/vnd.apple.mpegurl',
            license: const ContentLicense(
              spdxId: 'LicenseRef-PublicDomain',
              name: 'Public Domain',
            ),
            attribution: 'Personal Library',
            score: 85,
          ),
        ],
      ),
    );

    final cubit = DetailCubit(
      movies,
      sources,
      497,
      cinemaRepository: cinema,
      prebufferDelay: Duration.zero,
    );
    await cubit.load();
    await Future<void>.delayed(Duration.zero);

    expect(cinema.preparedSourceIds, ['server.best']);
    await cubit.close();
  });

  test(
    'PlayerBloc automatically falls back to next ranked server source on error',
    () async {
      final engine = FakePlaybackEngine();
      final cinema = _FakeCinemaRepo(failingSourceIds: const {'server.first'});

      const first = PlayerSource(
        url: 'http://127.0.0.1:8080/api/v1/stream/server.first',
        label: '1080p · MediaServer',
      );
      const second = PlayerSource(
        url: 'http://127.0.0.1:8080/api/v1/stream/server.second',
        label: '720p · MediaServer',
      );

      final bloc = PlayerBloc(
        args: const PlayerRouteArgs(
          source: first,
          sources: [first, second],
          sourceIds: {
            'http://127.0.0.1:8080/api/v1/stream/server.first': 'server.first',
            'http://127.0.0.1:8080/api/v1/stream/server.second':
                'server.second',
          },
          sourceId: 'server.first',
          isServerStream: true,
        ),
        engine: engine,
        cinemaRepository: cinema,
        profile: PlaybackProfile.nativeMpv,
        notReadyRetryDelay: const Duration(milliseconds: 1),
        timings: const PlayerTimings(
          firstFrame: Duration(milliseconds: 50),
          maxSilentStarts: 0,
        ),
      );

      bloc.add(const PlayerStarted());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      engine.report(
        const PlaybackStatus(
          playing: true,
          buffering: false,
          position: Duration(seconds: 1),
          duration: Duration(minutes: 90),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(cinema.requestedSessionSourceIds, [
        'server.first',
        'server.second',
      ]);
      expect(bloc.state.currentSource, second);
      expect(bloc.state.failure, isNull);

      await bloc.close();
    },
  );

  test(
    'PlayerBloc keeps playback alive on failed bitrate switch and suppresses stall in background',
    () async {
      final engine = FakePlaybackEngine();
      final cinema = _FakeCinemaRepo();

      const first = PlayerSource(
        url: 'http://127.0.0.1:8080/api/v1/stream/server.ok',
        label: '1080p · MediaServer',
      );

      final bloc = PlayerBloc(
        args: const PlayerRouteArgs(
          source: first,
          sources: [first],
          sourceIds: {
            'http://127.0.0.1:8080/api/v1/stream/server.ok': 'server.ok',
          },
          sourceId: 'server.ok',
          isServerStream: true,
        ),
        engine: engine,
        cinemaRepository: cinema,
        supportsBitrateCap: true,
        profile: PlaybackProfile.nativeMpv,
        notReadyRetryDelay: const Duration(milliseconds: 1),
        timings: const PlayerTimings(
          firstFrame: Duration(milliseconds: 50),
          stall: Duration(milliseconds: 40),
          maxSilentStarts: 0,
        ),
      );

      bloc.add(const PlayerStarted());
      await Future<void>.delayed(const Duration(milliseconds: 15));
      engine.report(
        const PlaybackStatus(
          playing: true,
          buffering: false,
          position: Duration(seconds: 5),
          duration: Duration(minutes: 90),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.loading, isFalse);

      // Backgrounding suppresses stall recovery while buffering.
      bloc.add(const PlayerAppBackgroundChanged(backgrounded: true));
      engine.report(
        const PlaybackStatus(
          playing: true,
          buffering: true,
          position: Duration(seconds: 5),
          duration: Duration(minutes: 90),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(bloc.state.isSeekBuffering, isFalse);
      expect(bloc.state.failure, isNull);

      // Returning to foreground restores normal state without errors.
      bloc.add(const PlayerAppBackgroundChanged(backgrounded: false));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(bloc.state.failure, isNull);

      await bloc.close();
    },
  );
}
