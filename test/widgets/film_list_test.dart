import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/widgets/film_card.dart';
import 'package:filmbuster/presentation/widgets/film_list.dart';
import 'package:filmbuster/presentation/widgets/film_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/focus.dart';
import '../support/inter.dart';
import '../support/mocks.dart';
import '../support/test_view.dart';

final _rows = find.byType(FilmRow);

Widget _list(
  List<TmdbMovie> movies, {
  ValueChanged<TmdbMovie>? onOpen,
  bool isDense = false,
}) => inApp(
  CustomScrollView(
    slivers: [
      FilmList(movies: movies, onOpen: onOpen ?? (_) {}, isDense: isDense),
    ],
  ),
);

void main() {
  setUpAll(loadInter);

  for (final (screen, size, columns) in [
    ('a phone', referencePhone, 1),
    ('a tablet', const Size(820, 1180), 1),
    ('a desktop', const Size(1280, 1100), 2),
    ('a large desktop', const Size(1920, 1100), 2),
  ]) {
    testWidgets('$screen shows a card, then rows in $columns column(s)', (
      tester,
    ) async {
      useViewSize(tester, size);

      await tester.pumpWidget(_list(Fixtures.movies(6)));

      expect(find.byType(FilmCard), findsOneWidget);
      final firstTop = tester.getTopLeft(_rows.first).dy;
      final firstLine = [
        for (var i = 0; i < _rows.evaluate().length; i++)
          if (tester.getTopLeft(_rows.at(i)).dy == firstTop) i,
      ];
      expect(firstLine, hasLength(columns));
    });
  }

  testWidgets('where height is short every film is a row', (tester) async {
    useViewSize(tester, referencePhone);

    await tester.pumpWidget(_list(Fixtures.movies(3), isDense: true));

    expect(find.byType(FilmCard), findsNothing);
    expect(_rows, findsNWidgets(3));
  });

  testWidgets('without films it takes no space', (tester) async {
    await tester.pumpWidget(_list(const []));

    expect(find.byType(FilmCard), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap opens the film', (tester) async {
    useViewSize(tester, referencePhone);
    final movies = Fixtures.movies(3);
    final opened = <TmdbMovie>[];
    await tester.pumpWidget(_list(movies, onOpen: opened.add));

    await tester.tap(find.byType(FilmCard));
    await tester.tap(find.text(movies[1].title));

    expect(opened, [movies[0], movies[1]]);
  });

  testWidgets('the keyboard walks the films and opens one', (tester) async {
    useKeyboardHighlight();
    useViewSize(tester, referencePhone);
    final movies = Fixtures.movies(3);
    final opened = <TmdbMovie>[];
    await tester.pumpWidget(_list(movies, onOpen: opened.add));

    await pressTab(tester);
    expect(focusIsIn(find.byType(FilmCard)), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(focusIsIn(_rows.first), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);

    expect(opened, [movies[1]]);
  });
}
