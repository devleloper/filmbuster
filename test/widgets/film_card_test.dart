import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/widgets/film_card.dart';
import 'package:filmbuster/presentation/widgets/no_poster_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/inter.dart';
import '../support/test_view.dart';

const _tagline = 'A young warrior looks for a dragon.';
const _overview = 'A lonely young woman searches for her baby dragon.';

const _sintel = TmdbMovie(
  id: 2,
  title: 'Sintel',
  releaseDate: '2010-09-27',
  runtime: 15,
  voteAverage: 7.5,
  genres: ['Animation', 'Fantasy'],
  tagline: _tagline,
  overview: _overview,
);

const _longTitle = TmdbMovie(
  id: 1,
  title: 'Cosmos Laundromat: First Cycle',
  releaseDate: '2015-08-10',
  runtime: 12,
  voteAverage: 7.1,
  genres: ['Science Fiction'],
  overview: _overview,
);

const _tablet = Size(768, 1024);
const _desktop = Size(1440, 900);

void main() {
  setUpAll(loadInter);

  Widget card(TmdbMovie movie) => inApp(
    SingleChildScrollView(
      child: FilmCard(movie: movie, onTap: () {}),
    ),
  );

  testWidgets('a phone shows the tagline and the genre', (tester) async {
    useViewSize(tester, referencePhone);
    await tester.pumpWidget(card(_sintel));

    expect(find.text(_tagline), findsOneWidget);
    expect(find.text('Animation'), findsOneWidget);
    expect(find.text(_overview), findsNothing);
  });

  testWidgets('a phone falls back to the description', (tester) async {
    useViewSize(tester, referencePhone);
    await tester.pumpWidget(card(_longTitle));

    expect(find.text(_overview), findsOneWidget);
  });

  testWidgets('a wide window shows the description', (tester) async {
    useViewSize(tester, _desktop);
    await tester.pumpWidget(card(_sintel));

    expect(find.text(_overview), findsOneWidget);
    expect(find.text(_tagline), findsNothing);
    expect(find.text('Animation'), findsNothing);
  });

  testWidgets('reads as one button with the facts about the film', (
    tester,
  ) async {
    useViewSize(tester, referencePhone);
    await tester.pumpWidget(card(_sintel));

    final semantics = tester.getSemantics(find.byType(FilmCard));
    expect(semantics, isSemantics(isButton: true, hasTapAction: true));
    for (final fact in ['Sintel', '2010, 15 min', '7.5', 'Animation']) {
      expect(semantics.label, contains(fact));
    }
  });

  testWidgets('a film without pictures keeps its card', (tester) async {
    useViewSize(tester, _desktop);
    await tester.pumpWidget(card(_sintel));

    expect(find.byType(NoPosterPlaceholder), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [compactPhone, referencePhone, _tablet, _desktop]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('a long title fits ${size.width} at text scale $scale', (
        tester,
      ) async {
        useViewSize(tester, size);
        useTextScale(tester, scale);
        await tester.pumpWidget(card(_longTitle));

        expect(tester.takeException(), isNull);
      });
    }
  }
}
