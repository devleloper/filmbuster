import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/film_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/focus.dart';
import '../support/inter.dart';
import '../support/test_view.dart';

const _sintel = TmdbMovie(
  id: 2,
  title: 'Sintel',
  releaseDate: '2010-09-27',
  runtime: 15,
  voteAverage: 7.5,
  genres: ['Animation', 'Fantasy'],
);

void main() {
  setUpAll(loadInter);

  Future<void> pumpRow(
    WidgetTester tester, {
    TmdbMovie movie = _sintel,
    VoidCallback? onTap,
  }) {
    useViewSize(tester, referencePhone);
    return tester.pumpWidget(
      inApp(
        Center(
          child: FilmRow(movie: movie, onTap: onTap ?? () {}),
        ),
      ),
    );
  }

  testWidgets('reads as one button with the facts about the film', (
    tester,
  ) async {
    await pumpRow(tester);

    final row = tester.getSemantics(find.byType(FilmRow));
    expect(row, isSemantics(isButton: true, hasTapAction: true));
    expect(row.label, contains('Sintel'));
    expect(row.label, contains('2010, 15 min'));
    expect(row.label, contains('7.5'));
    expect(row.label, contains('Animation'));
    expect(row.label, isNot(contains('No poster')));
  });

  testWidgets('a tap, Enter and Select each open the film once', (
    tester,
  ) async {
    var opened = 0;
    await pumpRow(tester, onTap: () => opened++);

    await tester.tap(find.byType(FilmRow));
    expect(opened, 1);

    await pressTab(tester);
    expect(focusIsIn(find.byType(FilmRow)), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(opened, 3);
  });

  testWidgets('shows the focus ring during keyboard navigation', (
    tester,
  ) async {
    useKeyboardHighlight();
    await pumpRow(tester);

    await pressTab(tester);

    expect(
      find.byType(FilmRow),
      paints
        ..rrect()
        ..rrect(color: AppFocus.haloColor)
        ..rrect(color: AppFocus.ringColor),
    );
  });

  testWidgets('names the genre of a film that comes with genre ids', (
    tester,
  ) async {
    await pumpRow(
      tester,
      movie: const TmdbMovie(id: 1, title: 'Dune', genreIds: [878, 12]),
    );

    expect(find.text('Science Fiction'), findsOneWidget);
  });

  testWidgets('leaves out what is not known about the film', (tester) async {
    await pumpRow(tester, movie: const TmdbMovie(id: 1, title: 'Dune'));

    expect(tester.getSemantics(find.byType(FilmRow)).label.trim(), 'Dune');
    expect(find.byIcon(Icons.star), findsNothing);
  });

  testWidgets('fits a narrow phone at double text size', (tester) async {
    await expectFitsCompactPhoneAtDoubleText(
      tester,
      inApp(
        SingleChildScrollView(
          child: FilmRow(
            movie: const TmdbMovie(
              id: 1,
              title: 'A remarkably long film title that takes several lines',
              releaseDate: '2010-09-27',
              runtime: 115,
              voteAverage: 7.5,
              genres: ['Documentary'],
            ),
            onTap: () {},
          ),
        ),
      ),
    );
  });

  testWidgets('meets WCAG text contrast', (tester) async {
    await pumpRow(tester);

    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });
}
