import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/widgets/app_progress_bar.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_card.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_reel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/mocks.dart';
import '../support/test_view.dart';

final _manyMovies = Fixtures.movies(20);

/// Pumps the reel on an iPhone Pro sized view.
Future<void> _pumpReel(WidgetTester tester) async {
  useViewSize(tester, referencePhone, pixelRatio: 3);
  await tester.pumpWidget(
    inApp(MoviePosterReel(movies: _manyMovies, onMovieTap: (_) {})),
  );
}

ScrollPosition _reelPosition(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable)).position;

Future<void> _flingToEnd(WidgetTester tester) async {
  final position = _reelPosition(tester);
  while (position.extentAfter > 0) {
    await tester.fling(find.byType(ListView), const Offset(-600, 0), 2000);
    await tester.pumpAndSettle();
  }
}

int _mountedCards() =>
    find.byType(MoviePosterCard, skipOffstage: false).evaluate().length;

void main() {
  group('with a few movies', () {
    final movies = Fixtures.movies(3);

    testWidgets('reports the tapped movie', (tester) async {
      TmdbMovie? opened;
      await tester.pumpWidget(
        inApp(
          Center(
            child: MoviePosterReel(
              movies: movies,
              onMovieTap: (m) => opened = m,
            ),
          ),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Open movie 2'));

      expect(opened, movies[1]);
    });

    testWidgets('its heading counts the movies for the eye only', (
      tester,
    ) async {
      await tester.pumpWidget(
        inApp(
          MoviePosterReel(movies: movies, title: 'Popular', onMovieTap: (_) {}),
        ),
      );

      expect(find.text('03'), findsOneWidget);
      expect(find.bySemanticsLabel('03'), findsNothing);
      expect(
        tester.getSemantics(find.text('Popular')),
        isSemantics(label: 'Popular', isHeader: true),
      );
    });

    testWidgets('watch progress is drawn and read out per movie', (
      tester,
    ) async {
      await tester.pumpWidget(
        inApp(
          MoviePosterReel(
            movies: movies,
            onMovieTap: (_) {},
            progressOf: (movie) => movie.id == 2 ? 0.5 : null,
            progressLabelOf: (movie) => 'halfway',
          ),
        ),
      );

      expect(find.byType(AppProgressBar), findsOneWidget);
      expect(find.bySemanticsLabel('Open movie 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Open movie 2, halfway'), findsOneWidget);
    });

    testWidgets('renders nothing without movies', (tester) async {
      await tester.pumpWidget(
        inApp(
          Center(
            child: MoviePosterReel(
              movies: const [],
              title: 'Popular',
              onMovieTap: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Popular'), findsNothing);
    });
  });

  testWidgets('scrolling a long reel keeps only the cards near the viewport '
      'mounted', (tester) async {
    await _pumpReel(tester);

    await _flingToEnd(tester);

    expect(_mountedCards(), lessThanOrEqualTo(8));
  });
}
