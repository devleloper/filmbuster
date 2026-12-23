import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/core/router/app_routes.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/l10n/app_localizations_en.dart';
import 'package:filmbuster/l10n/l10n.dart';
import 'package:filmbuster/presentation/features/search/bloc/search_cubit.dart';
import 'package:filmbuster/presentation/features/search/widgets/search_results.dart';
import 'package:filmbuster/presentation/widgets/feedback/shimmer_placeholder.dart';
import 'package:filmbuster/presentation/widgets/film_card.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_card.dart';
import 'package:filmbuster/presentation/widgets/no_poster_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shimmer/shimmer.dart';

import '../../../support/app.dart';
import '../../../support/inter.dart';
import '../../../support/mocks.dart';
import '../../../support/test_view.dart';

const _sintel = TmdbMovie(
  id: 7,
  title: 'Sintel',
  posterPath: '/sintel.jpg',
  backdropPath: '/sintel-still.jpg',
  releaseDate: '2010-09-30',
  voteAverage: 7.2,
  overview: 'A lonely young woman searches for her baby dragon.',
  genres: ['Animation'],
);

final _poster = find.byWidgetPredicate(
  (widget) =>
      widget is CachedNetworkImage && widget.imageUrl.endsWith('/sintel.jpg'),
);

void main() {
  late MockMovieRepository movies;
  late SearchCubit cubit;
  late FocusNode firstResult;
  late int cleared;
  late List<String> opened;

  setUpAll(loadInter);
  setUp(() {
    movies = MockMovieRepository();
    firstResult = FocusNode();
    cleared = 0;
    opened = [];
  });
  tearDown(() => firstResult.dispose());

  void answer(List<TmdbMovie> results) =>
      when(() => movies.search(any())).thenAnswer((_) async => results);

  Future<void> pumpResults(
    WidgetTester tester, {
    Size size = referencePhone,
    double pixelRatio = 1,
  }) {
    useViewSize(tester, size, pixelRatio: pixelRatio);
    cubit = SearchCubit(movies);
    addTearDown(cubit.close);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: BlocProvider.value(
              value: cubit,
              child: SearchResults(
                firstResultFocusNode: firstResult,
                suggestionsTitle: 'Open movies',
                onClear: () => cleared++,
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.detailPattern,
          builder: (_, state) {
            opened.add(state.uri.path);
            return const Scaffold();
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    return pumpRouterApp(tester, router);
  }

  Future<void> search(WidgetTester tester, String query) async {
    await cubit.search(query);
    await tester.pump();
  }

  testWidgets('before a search it asks for a title', (tester) async {
    await pumpResults(tester);

    expect(find.text('Enter a film title'), findsOneWidget);
    expect(find.byType(FilmCard), findsNothing);
  });

  testWidgets('before a search it suggests films, which open on a tap', (
    tester,
  ) async {
    when(() => movies.getPopular()).thenAnswer((_) async => const [_sintel]);
    await pumpResults(tester);
    await cubit.loadSuggestions();
    await tester.pump();

    expect(find.text('Open movies'), findsOneWidget);
    await tester.tap(find.byType(MoviePosterCard));
    await tester.pumpAndSettle();

    expect(opened, [AppRoutes.detail(_sintel.id)]);
    await unmountApp(tester);
  });

  group('while a search runs', () {
    Completer<List<TmdbMovie>> holdAnswer() {
      final response = Completer<List<TmdbMovie>>();
      when(() => movies.search(any())).thenAnswer((_) => response.future);
      return response;
    }

    testWidgets('placeholders stand in for the films', (tester) async {
      final response = holdAnswer();
      await pumpResults(tester);
      unawaited(cubit.search('sintel'));
      await tester.pump();

      expect(find.byType(ShimmerBox), findsWidgets);
      expect(find.byType(FilmCard), findsNothing);

      response.complete(const [_sintel]);
      await tester.pump();
      await tester.pump();

      expect(find.byType(ShimmerBox), findsNothing);
      expect(find.byType(FilmCard), findsOneWidget);
    });

    testWidgets('placeholders stand still under reduced motion', (
      tester,
    ) async {
      reduceMotion(tester);
      holdAnswer();
      await pumpResults(tester);
      unawaited(cubit.search('sintel'));
      await tester.pump();

      expect(find.byType(ShimmerBox), findsWidgets);
      expect(find.byType(Shimmer), findsNothing);
    });
  });

  testWidgets('nothing found gives advice and offers to clear the search', (
    tester,
  ) async {
    answer(const []);
    await pumpResults(tester);
    await search(tester, 'xyz');

    expect(find.text('Nothing found'), findsOneWidget);
    expect(find.text('Check the title or enter another one.'), findsOneWidget);
    await tester.tap(find.text('Clear search'));
    expect(cleared, 1);
  });

  testWidgets('a failure explains itself and Retry repeats the search', (
    tester,
  ) async {
    when(() => movies.search('sintel')).thenThrow(const NetworkFailure());
    await pumpResults(tester);
    await search(tester, 'sintel');
    expect(find.text('Search is unavailable'), findsOneWidget);
    expect(
      find.text(AppLocalizationsEn().failure(const NetworkFailure())),
      findsOneWidget,
    );

    answer(const [_sintel]);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(FilmCard), findsOneWidget);
    verify(() => movies.search('sintel')).called(2);
  });

  testWidgets('screen readers hear how many films were found', (tester) async {
    answer(Fixtures.movies(3));
    await pumpResults(tester);
    await search(tester, 'open');

    expect(
      tester.getSemantics(find.bySemanticsLabel('3 films found')),
      isSemantics(isLiveRegion: true),
    );
  });

  testWidgets('screen readers hear that nothing was found', (tester) async {
    answer(const []);
    await pumpResults(tester);
    await search(tester, 'xyz');

    expect(
      tester.getSemantics(find.text('Nothing found')),
      isSemantics(isLiveRegion: true),
    );
  });

  testWidgets('a film is one button that says its title once', (tester) async {
    answer(const [_sintel]);
    await pumpResults(tester);
    await search(tester, 'sintel');

    final film = find.bySemanticsLabel(RegExp('Sintel'));
    expect(film, findsOneWidget);
    expect(
      tester.getSemantics(film),
      isSemantics(isButton: true, hasTapAction: true, isFocusable: true),
    );
  });

  testWidgets('a tap opens the film', (tester) async {
    answer(const [_sintel]);
    await pumpResults(tester);
    await search(tester, 'sintel');

    await tester.tap(find.byType(FilmCard));
    await tester.pumpAndSettle();

    expect(opened, [AppRoutes.detail(_sintel.id)]);
    await unmountApp(tester);
  });

  testWidgets('decodes the poster at its display size from w342', (
    tester,
  ) async {
    answer(const [_sintel]);
    await pumpResults(tester, pixelRatio: 3);
    await search(tester, 'sintel');

    final image = tester.widget<CachedNetworkImage>(_poster);
    expect(image.memCacheWidth, 66 * 3);
    expect(image.imageUrl, 'https://image.tmdb.org/t/p/w342/sintel.jpg');
  });

  testWidgets('a poster that fails to load gives way to the placeholder', (
    tester,
  ) async {
    answer(const [_sintel]);
    await pumpResults(tester);
    await search(tester, 'sintel');

    final image = tester.widget<CachedNetworkImage>(_poster);
    final shownOnError = image.errorWidget!(
      tester.element(_poster),
      image.imageUrl,
      Exception('404'),
    );
    await tester.pumpWidget(inApp(shownOnError));

    expect(find.byType(NoPosterPlaceholder), findsOneWidget);
  });

  group('at double text size on the narrowest phone', () {
    Future<void> expectFits(WidgetTester tester, String query) async {
      useTextScale(tester, 2);
      await pumpResults(tester, size: compactPhone);
      await search(tester, query);
      expect(tester.takeException(), isNull);
    }

    testWidgets('films fit', (tester) async {
      answer(const [
        TmdbMovie(
          id: 1,
          title: 'Cosmos Laundromat: First Cycle',
          releaseDate: '2015-08-10',
          runtime: 12,
          voteAverage: 7.1,
          genres: ['Science Fiction'],
        ),
      ]);
      await expectFits(tester, 'cosmos');
      expect(find.byType(FilmCard), findsOneWidget);
    });

    testWidgets('the empty answer fits', (tester) async {
      answer(const []);
      await expectFits(tester, 'the assassination of jesse james');
    });
  });
}
