import 'dart:async';

import 'package:filmbuster/data/local/app_preferences_impl.dart';
import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/features/home/bloc/home_cubit.dart';
import 'package:filmbuster/presentation/features/home/layouts/home_layout.dart';
import 'package:filmbuster/presentation/features/home/widgets/film_showcase.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/adaptive/adaptive_scaffold.dart';
import 'package:filmbuster/presentation/widgets/ambient/ambient_light.dart';
import 'package:filmbuster/presentation/widgets/app_progress_bar.dart';
import 'package:filmbuster/presentation/widgets/feedback/status_views.dart';
import 'package:filmbuster/presentation/widgets/focusable_lift_card.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_reel.dart';
import 'package:filmbuster/presentation/widgets/navigation/app_tab.dart';
import 'package:filmbuster/presentation/widgets/navigation/glass_nav_bar.dart';
import 'package:filmbuster/presentation/widgets/page_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../support/app.dart';
import '../../../support/focus.dart';
import '../../../support/inter.dart';
import '../../../support/mocks.dart';
import '../../../support/opacity.dart';
import '../../../support/shared_preferences.dart';
import '../../../support/test_view.dart';

final _movies = Fixtures.movies(3);

void main() {
  late MockMovieRepository repository;

  setUpAll(loadInter);
  setUp(() {
    repository = MockMovieRepository();
    repository.stubCatalogues(_movies);
  });

  Future<HomeCubit> pumpLayout(
    WidgetTester tester, {
    HomeRefresh refresh = HomeRefresh.pull,
    bool isDemo = false,
    Duration settle = const Duration(seconds: 1),
  }) async {
    final cubit = HomeCubit(repository);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      afterSplash(
        BlocProvider.value(
          value: cubit,
          child: HomeLayout(refresh: refresh, isDemo: isDemo),
        ),
      ),
    );
    await cubit.load();
    await tester.pump(settle);
    return cubit;
  }

  testWidgets('with reduced motion the rails appear at once', (tester) async {
    reduceMotion(tester);

    await pumpLayout(tester, settle: Duration.zero);

    final rails = find.byType(MoviePosterReel);
    expect(rails, findsWidgets);
    for (final rail in rails.evaluate()) {
      expect(paintedOpacityOf(tester, find.byWidget(rail.widget)), 1);
    }
    await unmountApp(tester);
  });

  testWidgets('touch reloads by pulling the page down', (tester) async {
    await pumpLayout(tester, refresh: HomeRefresh.pull);
    clearInteractions(repository);

    await tester.fling(find.text('Popular'), const Offset(0, 400), 1000);
    await pumpASecond(tester);

    verify(repository.getPopular).called(1);
    expect(find.byType(MoviePosterReel), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('the refresh button in the header reloads', (tester) async {
    await pumpLayout(tester, refresh: HomeRefresh.button);
    expect(find.byType(RefreshIndicator), findsNothing);
    final reloaded = Completer<List<TmdbMovie>>();
    when(repository.getPopular).thenAnswer((_) => reloaded.future);

    await tester.tap(find.bySemanticsLabel('Refresh catalogue'));
    await tester.pump();
    expect(find.byType(LoadingStateView), findsOneWidget);

    reloaded.complete(_movies);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MoviePosterReel), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('the refresh button keeps the focus while the page reloads', (
    tester,
  ) async {
    useViewSize(tester, const Size(1280, 720));
    await pumpLayout(tester, refresh: HomeRefresh.button);
    final refresh = find.bySemanticsLabel('Refresh catalogue');
    while (!focusIsIn(refresh)) {
      await pressTab(tester);
    }
    final reloaded = Completer<List<TmdbMovie>>();
    when(repository.getPopular).thenAnswer((_) => reloaded.future);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.byType(LoadingStateView), findsOneWidget);
    expect(focusIsIn(refresh), isTrue);

    reloaded.complete(_movies);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FilmShowcase), findsOneWidget);
    expect(focusIsIn(refresh), isTrue);
    await unmountApp(tester);
  });

  testWidgets('an empty catalogue explains itself and offers a refresh', (
    tester,
  ) async {
    repository.stubCatalogues(const []);
    await pumpLayout(tester);

    expect(find.text('Nothing to show yet'), findsOneWidget);

    when(repository.getPopular).thenAnswer((_) async => _movies);
    await tester.tap(find.text('Refresh catalogue'));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Nothing to show yet'), findsNothing);
    expect(find.byType(MoviePosterReel), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('a media change the rails do not use leaves them as they are', (
    tester,
  ) async {
    await pumpLayout(tester);
    final rail = tester.widget(find.byType(MoviePosterReel).first);

    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();

    expect(tester.widget(find.byType(MoviePosterReel).first), same(rail));
    await unmountApp(tester);
  });

  testWidgets('demo names its one shelf after the bundled catalogue', (
    tester,
  ) async {
    await pumpLayout(tester, isDemo: true);

    expect(find.byType(MoviePosterReel), findsOneWidget);
    expect(find.text('Open movies'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('the light behind the page follows the film in the showcase', (
    tester,
  ) async {
    repository.stubCatalogues(const [
      TmdbMovie(id: 1, title: 'Dune', posterPath: '/dune.jpg'),
      TmdbMovie(id: 2, title: 'Arrival', posterPath: '/arrival.jpg'),
      TmdbMovie(id: 3, title: 'Sicario', posterPath: '/sicario.jpg'),
    ]);
    String? litBy() =>
        tester.widget<AmbientLight>(find.byType(AmbientLight)).picture;
    await pumpLayout(tester);
    expect(litBy(), '/dune.jpg');

    await tester.pump(AppDurations.showcaseInterval);
    await tester.pump();

    expect(litBy(), '/arrival.jpg');
    await unmountApp(tester);
  });

  for (final window in const [
    Size(390, 844),
    Size(844, 390),
    Size(1280, 720),
    Size(1440, 900),
    Size(1920, 1080),
  ]) {
    testWidgets('the first shelf starts in view below the showcase in a '
        '${window.width.toInt()}x${window.height.toInt()} window', (
      tester,
    ) async {
      useViewSize(tester, window);
      await pumpLayout(tester, isDemo: true);

      final shelf = tester.getRect(find.byType(MoviePosterReel));
      final poster = tester.getRect(find.byType(FocusableLiftCard).first);
      expect(
        shelf.top,
        greaterThanOrEqualTo(tester.getRect(find.byType(FilmShowcase)).bottom),
      );
      expect(window.height - poster.top, greaterThanOrEqualTo(60));
      await unmountApp(tester);
    });
  }

  testWidgets('a film being watched stands on the first shelf with its '
      'progress', (tester) async {
    final preferences = AppPreferencesImpl(InMemorySharedPreferences());
    await preferences.setPlaybackPosition(
      AppMode.demo,
      2,
      const Duration(minutes: 5),
    );
    repository.stubCatalogues(const [
      TmdbMovie(id: 1, title: 'Dune', runtime: 155),
      TmdbMovie(id: 2, title: 'Sintel', runtime: 10),
    ]);
    final cubit = HomeCubit(
      repository,
      preferences: preferences,
      mode: AppMode.demo,
    );
    addTearDown(cubit.close);
    useViewSize(tester, const Size(1440, 1400));
    await tester.pumpWidget(
      afterSplash(
        BlocProvider.value(
          value: cubit,
          child: const HomeLayout(refresh: HomeRefresh.pull, isDemo: true),
        ),
      ),
    );
    await cubit.load();
    await tester.pump(const Duration(seconds: 1));

    final shelves = tester.widgetList<MoviePosterReel>(
      find.byType(MoviePosterReel),
    );
    expect(shelves.map((shelf) => shelf.title), [
      'Continue watching',
      'Open movies',
    ]);
    expect(shelves.first.movies.map((movie) => movie.title), ['Sintel']);
    expect(find.byType(AppProgressBar), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a phone keeps Refresh and About on both sides of the bar', (
    tester,
  ) async {
    useViewSize(tester, const Size(390, 844));
    final cubit = HomeCubit(repository);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      afterSplash(
        AdaptiveScaffold(
          leanback: false,
          currentTab: AppTab.home,
          onTap: (_) {},
          body: BlocProvider.value(
            value: cubit,
            child: const HomeLayout(refresh: HomeRefresh.pull),
          ),
        ),
      ),
    );
    await cubit.load();
    await tester.pump(const Duration(seconds: 1));

    final bar = tester.getRect(find.byType(GlassNavBar));
    final refresh = tester.getRect(find.bySemanticsLabel('Refresh catalogue'));
    final about = tester.getRect(find.bySemanticsLabel('About'));
    expect(refresh.right, lessThanOrEqualTo(bar.left));
    expect(about.left, greaterThanOrEqualTo(bar.right));
    expect(refresh.center.dy, moreOrLessEquals(bar.center.dy));
    expect(about.center.dy, moreOrLessEquals(bar.center.dy));
    await unmountApp(tester);
  });

  final landscapePhones = <String, void Function(WidgetTester)>{
    '1600 x 720 dp': (tester) => useViewSize(tester, const Size(1600, 720)),
    '2400 x 1080 px': (tester) => usePhoneView(tester, landscape: true),
  };
  for (final MapEntry(key: name, value: useView) in landscapePhones.entries) {
    testWidgets(
      'a landscape phone keeps the showcase controls above the tab bar ($name)',
      (tester) async {
        useView(tester);
        final cubit = HomeCubit(repository);
        addTearDown(cubit.close);
        await tester.pumpWidget(
          afterSplash(
            AdaptiveScaffold(
              leanback: false,
              currentTab: AppTab.home,
              onTap: (_) {},
              body: BlocProvider.value(
                value: cubit,
                child: const HomeLayout(refresh: HomeRefresh.pull),
              ),
            ),
          ),
        );
        await cubit.load();
        await tester.pump(const Duration(seconds: 1));

        expect(
          tester.getRect(find.byType(PageIndicator)).bottom,
          lessThanOrEqualTo(tester.getRect(find.byType(GlassNavBar)).top),
        );
        await unmountApp(tester);
      },
    );
  }
}
