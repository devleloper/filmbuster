import 'package:filmbuster/domain/models/tmdb_movie_details.dart';
import 'package:filmbuster/presentation/features/detail/widgets/film_facts.dart';
import 'package:filmbuster/presentation/widgets/no_poster_placeholder.dart';
import 'package:filmbuster/presentation/widgets/rating_label.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/inter.dart';
import '../../../support/test_view.dart';
import '../../../support/text_layout.dart';

const _desktop = Size(1280, 800);

const _sintel = TmdbMovieDetails(
  id: 1,
  title: 'Sintel',
  releaseDate: '2010-09-30',
  runtime: 15,
  voteAverage: 7.24,
  genres: ['Animation', 'Fantasy'],
);

void main() {
  setUpAll(loadInter);

  testWidgets('names the year, length, rating and genres', (tester) async {
    useViewSize(tester, _desktop);
    await tester.pumpWidget(inApp(const FilmFacts(detail: _sintel)));

    expect(find.textContaining('2010'), findsOneWidget);
    expect(find.textContaining('15 min'), findsOneWidget);
    expect(find.text('7.2'), findsOneWidget);
    expect(find.textContaining('Animation'), findsOneWidget);
    expect(find.textContaining('Fantasy'), findsOneWidget);
  });

  testWidgets('a phone names only the first genre', (tester) async {
    useViewSize(tester, referencePhone);
    await tester.pumpWidget(inApp(const FilmFacts(detail: _sintel)));

    expect(find.text('Animation'), findsOneWidget);
    expect(find.textContaining('Fantasy'), findsNothing);
  });

  testWidgets('screen readers get the title as a heading and the facts as a '
      'list without separators', (tester) async {
    useViewSize(tester, _desktop);
    await tester.pumpWidget(inApp(const FilmFacts(detail: _sintel)));

    expect(
      tester.getSemantics(find.text('Sintel')),
      isSemantics(label: 'Sintel', isHeader: true),
    );
    expect(find.bySemanticsLabel(RegExp('2010, 15 min')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Animation, Fantasy')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('·')), findsNothing);
  });

  testWidgets('leaves out what is not known', (tester) async {
    await tester.pumpWidget(
      inApp(const FilmFacts(detail: TmdbMovieDetails(id: 1, title: 'Sintel'))),
    );

    expect(find.text('Sintel'), findsOneWidget);
    expect(find.text('No poster'), findsOneWidget);
    expect(find.byType(Text), findsNWidgets(2));
    expect(find.byType(RatingLabel), findsNothing);
  });

  testWidgets('a desktop shows a larger poster and title than a phone', (
    tester,
  ) async {
    Future<(double, double)> sizesIn(Size window) async {
      useViewSize(tester, window);
      await tester.pumpWidget(inApp(const FilmFacts(detail: _sintel)));
      return (
        tester.getSize(find.byType(NoPosterPlaceholder)).height,
        drawnStyleOf(tester, find.text('Sintel')).fontSize!,
      );
    }

    final (phonePoster, phoneTitle) = await sizesIn(referencePhone);
    final (desktopPoster, desktopTitle) = await sizesIn(_desktop);

    expect(desktopPoster, greaterThan(phonePoster));
    expect(desktopTitle, greaterThan(phoneTitle));
  });

  testWidgets('a long title at double text size fits the narrowest phone', (
    tester,
  ) async {
    const title = 'The Assassination of Jesse James by the Coward Robert Ford';
    await expectFitsCompactPhoneAtDoubleText(
      tester,
      inApp(
        const SingleChildScrollView(
          child: FilmFacts(
            detail: TmdbMovieDetails(
              id: 1,
              title: title,
              releaseDate: '2007-09-20',
              runtime: 160,
              voteAverage: 7,
              genres: ['Science Fiction', 'Documentary', 'Adventure'],
            ),
          ),
        ),
      ),
    );

    expect(find.text(title), findsOneWidget);
  });

  for (final window in [referencePhone, _desktop]) {
    testWidgets(
      'pins title to top of poster and info block to bottom at ${window.width.toInt()}x${window.height.toInt()}',
      (tester) async {
        useViewSize(tester, window);
        await tester.pumpWidget(inApp(const FilmFacts(detail: _sintel)));

        final poster = tester.getRect(find.byType(NoPosterPlaceholder));
        final title = tester.getRect(find.text('Sintel'));
        final meta = tester.getRect(find.textContaining('2010'));
        final genres = tester.getRect(find.textContaining('Animation'));

        expect(title.top - poster.top, inInclusiveRange(-2, 6));
        expect(poster.bottom - genres.bottom, inInclusiveRange(-2, 6));
        expect(meta.top - title.bottom, greaterThanOrEqualTo(12));
      },
    );
  }
}
