import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/core/router/app_routes.dart';
import 'package:filmbuster/core/router/route_args.dart';
import 'package:filmbuster/data/local/app_preferences_impl.dart';
import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/models/content_license.dart';
import 'package:filmbuster/domain/models/movie_source.dart';
import 'package:filmbuster/domain/models/tmdb_movie_details.dart';
import 'package:filmbuster/domain/models/watch_providers.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:filmbuster/presentation/features/detail/bloc/detail_cubit.dart';
import 'package:filmbuster/presentation/features/detail/layouts/detail_layout.dart';
import 'package:filmbuster/presentation/features/detail/widgets/play_section.dart';
import 'package:filmbuster/presentation/features/detail/widgets/where_to_watch_section.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/app.dart';
import '../../support/mocks.dart';
import '../../support/shared_preferences.dart';
import '../../support/test_view.dart';

class _MockCinemaRepository extends Mock implements CinemaRepository {}

const _movieDetail = TmdbMovieDetails(
  id: 550,
  title: 'Example Film',
  overview: 'A test synopsis.',
  runtime: 100,
  releaseDate: '2024-05-01',
  voteAverage: 8.1,
);

final _ccLicense = ContentLicense(
  spdxId: 'CC-BY-3.0',
  name: 'CC BY 3.0',
  url: Uri.parse('https://creativecommons.org/licenses/by/3.0/'),
);

final _directSource = MovieSource(
  id: 'src-1',
  providerName: 'Open movies',
  kind: SourceKind.direct,
  url: Uri.parse('https://cdn.example.com/movie-1080p.mp4'),
  quality: '1080p',
  mimeType: 'video/mp4',
  sizeBytes: 1500 * 1024 * 1024,
  license: _ccLicense,
  attribution: '© Blender Foundation',
  sourcePageUrl: Uri.parse('https://studio.blender.org/films/sintel/'),
);

final _streamSource = MovieSource(
  id: 'src-2',
  providerName: 'Library',
  kind: SourceKind.stream,
  url: Uri.parse('https://media.home.arpa/api/v1/stream/src-2'),
  quality: '720p',
  mimeType: 'video/x-matroska',
  sizeBytes: 900 * 1024 * 1024,
  license: _ccLicense,
  attribution: 'Personal library',
  delivery: SourceDelivery.hls,
);

final _watchProviders = WatchProviderResult(
  tmdbId: 550,
  region: 'US',
  availableRegions: const ['US', 'DE', 'GB'],
  link: Uri.parse('https://www.themoviedb.org/movie/550/watch?locale=US'),
  attribution: 'Availability data by JustWatch',
  stream: const [WatchProviderEntry(providerId: 8, name: 'StreamFlix')],
  free: const [WatchProviderEntry(providerId: 9, name: 'FreeTube')],
  ads: const [WatchProviderEntry(providerId: 10, name: 'AdView')],
  rent: const [WatchProviderEntry(providerId: 11, name: 'RentBox')],
  buy: const [WatchProviderEntry(providerId: 12, name: 'BuyStore')],
);

void main() {
  late MockMovieRepository movies;
  late MockMovieSourcesRepository sourcesRepo;
  late _MockCinemaRepository cinema;

  setUp(() {
    movies = MockMovieRepository();
    sourcesRepo = MockMovieSourcesRepository();
    cinema = _MockCinemaRepository();
    when(() => movies.getDetails(550)).thenAnswer((_) async => _movieDetail);
  });

  group('DetailCubit resume & watch providers', () {
    test('loads saved playback position between 5s and 95% runtime', () async {
      final prefs = AppPreferencesImpl(InMemorySharedPreferences());
      await prefs.setPlaybackPosition(
        AppMode.demo,
        550,
        const Duration(minutes: 12, seconds: 34),
      );
      when(
        () => sourcesRepo.getSources(550),
      ).thenAnswer((_) async => MovieSourceList(results: [_directSource]));

      final cubit = DetailCubit(
        movies,
        sourcesRepo,
        550,
        preferences: prefs,
        mode: AppMode.demo,
      );
      await cubit.load();

      final state = cubit.state as DetailSuccess;
      expect(state.savedPosition, const Duration(minutes: 12, seconds: 34));
      await cubit.close();
    });

    test(
      'ignores saved positions under 5s or at/past 95% of runtime',
      () async {
        final prefs = AppPreferencesImpl(InMemorySharedPreferences());
        when(
          () => sourcesRepo.getSources(550),
        ).thenAnswer((_) async => MovieSourceList(results: [_directSource]));

        await prefs.setPlaybackPosition(
          AppMode.demo,
          550,
          const Duration(seconds: 3),
        );
        var cubit = DetailCubit(movies, sourcesRepo, 550, preferences: prefs);
        await cubit.load();
        expect((cubit.state as DetailSuccess).savedPosition, isNull);
        await cubit.close();

        // 96 minutes of 100-minute runtime is >= 95%.
        await prefs.setPlaybackPosition(
          AppMode.demo,
          550,
          const Duration(minutes: 96),
        );
        cubit = DetailCubit(movies, sourcesRepo, 550, preferences: prefs);
        await cubit.load();
        expect((cubit.state as DetailSuccess).savedPosition, isNull);
        await cubit.close();
      },
    );

    test(
      'fetches Where to watch in Cinema mode when no playable sources exist',
      () async {
        when(
          () => sourcesRepo.getSources(550),
        ).thenAnswer((_) async => const MovieSourceList());
        when(
          () => cinema.getWatchProviders(550, region: 'US'),
        ).thenAnswer((_) async => _watchProviders);
        when(() => cinema.getWatchProviders(550, region: 'DE')).thenAnswer(
          (_) async => const WatchProviderResult(
            tmdbId: 550,
            region: 'DE',
            availableRegions: ['US', 'DE', 'GB'],
            attribution: 'Availability data by JustWatch',
          ),
        );

        final cubit = DetailCubit(
          movies,
          sourcesRepo,
          550,
          cinemaRepository: cinema,
          mode: AppMode.cinema,
        );
        await cubit.load();

        var state = cubit.state as DetailSuccess;
        expect(state.watchProviders, isA<WatchProvidersLoaded>());
        expect(
          (state.watchProviders as WatchProvidersLoaded).result.stream.length,
          1,
        );

        await cubit.changeWatchRegion('de');
        state = cubit.state as DetailSuccess;
        expect(state.watchRegion, 'DE');
        expect(
          (state.watchProviders as WatchProvidersLoaded).result.isEmpty,
          isTrue,
        );
        await cubit.close();
      },
    );
  });

  group('PlaySection & SourcesSheet', () {
    testWidgets(
      'shows Resume from MM:SS and Start over when savedPosition exists',
      (tester) async {
        var resumed = false;
        var startedOver = false;
        await tester.pumpWidget(
          inApp(
            PlaySection(
              title: 'Example Film',
              sources: SourcesLoaded(playable: [_directSource], partial: false),
              savedPosition: const Duration(minutes: 4, seconds: 9),
              onPlay: () => startedOver = true,
              onResume: () => resumed = true,
              onRetry: () {},
            ),
          ),
        );

        expect(find.text('Resume from 04:09'), findsOneWidget);
        expect(find.text('Start over'), findsOneWidget);
        expect(find.text('Other sources'), findsNothing);

        await tester.tap(find.text('Resume from 04:09'));
        await tester.tap(find.text('Start over'));
        expect(resumed, isTrue);
        expect(startedOver, isTrue);
      },
    );

    testWidgets(
      'single source launches directly; multiple sources open Choose a source modal',
      (tester) async {
        usePhoneView(tester);
        PlayerRouteArgs? launched;

        Future<void> pumpDetail(List<MovieSource> list) async {
          when(
            () => sourcesRepo.getSources(550),
          ).thenAnswer((_) async => MovieSourceList(results: list));
          final cubit = DetailCubit(movies, sourcesRepo, 550);
          await cubit.load();
          addTearDown(cubit.close);

          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => BlocProvider<DetailCubit>.value(
                  value: cubit,
                  child: const DetailLayout(),
                ),
              ),
              GoRoute(
                path: AppRoutes.player,
                builder: (_, state) {
                  launched = state.extra as PlayerRouteArgs?;
                  return const Scaffold(body: Text('player-screen'));
                },
              ),
            ],
          );
          await tester.pumpWidget(
            MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
          );
          await tester.pumpAndSettle();
        }

        // 1 source: direct launch, no Other sources link.
        await pumpDetail([_directSource]);
        expect(find.text('Other sources'), findsNothing);
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();
        expect(find.text('player-screen'), findsOneWidget);
        expect(launched?.sourceId, 'src-1');
        expect(launched?.isServerStream, isFalse);

        // 2 sources: Play opens Choose a source modal and Other sources is visible.
        launched = null;
        await pumpDetail([_directSource, _streamSource]);
        expect(find.text('Other sources'), findsOneWidget);
        await tester.tap(find.text('Play'));
        await tester.pumpAndSettle();

        expect(find.text('Choose a source'), findsOneWidget);
        expect(find.text('Open movies'), findsOneWidget);
        expect(find.text('Library'), findsOneWidget);
        expect(
          find.textContaining('Converted for this device'),
          findsOneWidget,
        );

        await tester.tap(find.text('Library'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Play').last);
        await tester.pumpAndSettle();

        expect(find.text('player-screen'), findsOneWidget);
        expect(launched?.sourceId, 'src-2');
        expect(launched?.isServerStream, isTrue);
      },
    );
  });

  group('WhereToWatchSection', () {
    testWidgets(
      'renders provider groups, TMDB link, JustWatch credit, and filterable region sheet',
      (tester) async {
        usePhoneView(tester);
        String? pickedRegion;

        await tester.pumpWidget(
          inApp(
            SingleChildScrollView(
              child: WhereToWatchSection(
                status: WatchProvidersLoaded(_watchProviders),
                region: 'US',
                onRegionChanged: (r) => pickedRegion = r,
                onRetry: () {},
              ),
            ),
          ),
        );

        expect(find.text('Where to watch'), findsOneWidget);
        expect(find.text('Region: US'), findsOneWidget);
        expect(find.text('Stream'), findsOneWidget);
        expect(find.text('Free'), findsOneWidget);
        expect(find.text('With ads'), findsOneWidget);
        expect(find.text('Rent'), findsOneWidget);
        expect(find.text('Buy'), findsOneWidget);
        expect(find.text('See all options on TMDB'), findsOneWidget);
        expect(find.text('Availability data by JustWatch'), findsOneWidget);

        await tester.tap(find.text('Region: US'));
        await tester.pumpAndSettle();
        expect(find.text('Choose region'), findsOneWidget);

        await tester.enterText(find.byType(EditableText), 'DE');
        await tester.pumpAndSettle();
        await tester.tap(find.text('DE').last);
        await tester.pumpAndSettle();

        expect(pickedRegion, 'DE');
      },
    );

    testWidgets('shows inline error with Retry without breaking the screen', (
      tester,
    ) async {
      var retried = false;
      await tester.pumpWidget(
        inApp(
          WhereToWatchSection(
            status: const WatchProvidersFailed(
              NetworkFailure(message: 'No network'),
            ),
            region: 'US',
            onRegionChanged: (_) {},
            onRetry: () => retried = true,
          ),
        ),
      );

      expect(find.text("Couldn't load where to watch."), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);
    });
  });
}
