import 'package:filmbuster/data/local/app_preferences_impl.dart';
import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/features/home/bloc/home_cubit.dart';
import 'package:filmbuster/presentation/features/home/layouts/home_layout.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_reel.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../support/app.dart';
import '../../../support/mocks.dart';
import '../../../support/shared_preferences.dart';
import '../../../support/test_view.dart';

TmdbMovie _movie(int id, String title) =>
    TmdbMovie(id: id, title: title, overview: '', voteAverage: 7.5);

void main() {
  late MockMovieRepository movies;

  setUp(() {
    movies = MockMovieRepository();
    when(
      () => movies.getPopular(),
    ).thenAnswer((_) async => [_movie(1, 'Alpha'), _movie(2, 'Beta')]);
    when(
      () => movies.getTopRated(),
    ).thenAnswer((_) async => [_movie(2, 'Beta')]);
    when(
      () => movies.getTrending(),
    ).thenAnswer((_) async => [_movie(3, 'Gamma')]);
  });

  group('HomeCubit continue watching', () {
    test(
      'populates continue watching from saved positions in the active mode',
      () async {
        final prefs = AppPreferencesImpl(InMemorySharedPreferences());
        await prefs.setPlaybackPosition(
          AppMode.demo,
          2,
          const Duration(minutes: 15),
        );
        await prefs.setPlaybackPosition(
          AppMode.demo,
          1,
          const Duration(seconds: 2),
        );

        final cubit = HomeCubit(movies, preferences: prefs, mode: AppMode.demo);
        await cubit.load();

        final state = cubit.state as HomeSuccess;
        expect(state.continueWatching.map((m) => m.id), [2]);
        expect(state.watchProgress[2], isNotNull);
        expect(state.watchProgress[2], greaterThan(0));
        await cubit.close();
      },
    );

    test('isolates continue watching between Demo and Cinema modes', () async {
      final prefs = AppPreferencesImpl(InMemorySharedPreferences());
      await prefs.setPlaybackPosition(
        AppMode.demo,
        1,
        const Duration(minutes: 10),
      );
      await prefs.setPlaybackPosition(
        AppMode.cinema,
        3,
        const Duration(minutes: 20),
      );

      final demoCubit = HomeCubit(
        movies,
        preferences: prefs,
        mode: AppMode.demo,
      );
      await demoCubit.load();
      expect(
        (demoCubit.state as HomeSuccess).continueWatching.map((m) => m.id),
        [1],
      );
      await demoCubit.close();

      final cinemaCubit = HomeCubit(
        movies,
        preferences: prefs,
        mode: AppMode.cinema,
      );
      await cinemaCubit.load();
      expect(
        (cinemaCubit.state as HomeSuccess).continueWatching.map((m) => m.id),
        [3],
      );
      await cinemaCubit.close();
    });

    test('omits continue watching when no positions are saved', () async {
      final prefs = AppPreferencesImpl(InMemorySharedPreferences());
      final cubit = HomeCubit(movies, preferences: prefs, mode: AppMode.demo);
      await cubit.load();

      final state = cubit.state as HomeSuccess;
      expect(state.continueWatching, isEmpty);
      expect(state.watchProgress, isEmpty);
      await cubit.close();
    });
  });

  group('HomeLayout continue watching rail', () {
    testWidgets(
      'renders Continue watching first when populated and hides when empty',
      (tester) async {
        usePhoneView(tester);
        final prefs = AppPreferencesImpl(InMemorySharedPreferences());
        await prefs.setPlaybackPosition(
          AppMode.demo,
          2,
          const Duration(minutes: 18),
        );

        final cubit = HomeCubit(movies, preferences: prefs, mode: AppMode.demo);
        await cubit.load();

        await tester.pumpWidget(
          afterSplash(
            BlocProvider<HomeCubit>.value(
              value: cubit,
              child: const HomeLayout(refresh: HomeRefresh.pull, isDemo: true),
            ),
          ),
        );
        await pumpASecond(tester);

        final reels = tester
            .widgetList<MoviePosterReel>(find.byType(MoviePosterReel))
            .toList();
        expect(reels.first.title, 'Continue watching');
        expect(reels.first.movies.map((m) => m.id), [2]);
        expect(
          reels.first.progressOf?.call(reels.first.movies.first),
          isNotNull,
        );

        await prefs.clearPlaybackPosition(AppMode.demo, 2);
        await cubit.refresh();
        await pumpASecond(tester);

        expect(find.text('Continue watching'), findsNothing);

        await cubit.close();
        await unmountApp(tester);
      },
    );
  });
}
