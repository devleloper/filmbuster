import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/features/home/widgets/showcase_texts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/inter.dart';
import '../../../support/test_view.dart';
import '../../../support/text_layout.dart';

const _phone = Size(390, 844);
const _desktop = Size(1440, 900);

const _sintel = TmdbMovie(
  id: 1,
  title: 'Sintel',
  releaseDate: '2010-09-30',
  runtime: 15,
  genres: ['Animation', 'Fantasy'],
  tagline: 'A warrior looks for her dragon.',
  overview: 'A lonely young woman befriends a dragon.',
);

void main() {
  setUpAll(loadInter);

  Future<void> pumpTexts(
    WidgetTester tester, {
    TmdbMovie movie = _sintel,
    Size window = _phone,
  }) {
    useViewSize(tester, window);
    return tester.pumpWidget(
      inApp(
        Align(
          alignment: Alignment.topLeft,
          child: ShowcaseTexts(movie: movie),
        ),
      ),
    );
  }

  testWidgets('names the year, the first genre and the length', (tester) async {
    await pumpTexts(tester);

    expect(
      find.text('2010     ·     Animation     ·     15 min'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('2010, Animation, 15 min'), findsOneWidget);
  });

  testWidgets('a film from a server names its genre too', (tester) async {
    await pumpTexts(
      tester,
      movie: const TmdbMovie(
        id: 2,
        title: 'Arrival',
        releaseDate: '2016-11-10',
        genreIds: [878, 18, 9648],
      ),
    );

    expect(find.text('2016     ·     Science Fiction'), findsOneWidget);
  });

  testWidgets('a film of which only the title is known shows nothing else', (
    tester,
  ) async {
    await pumpTexts(tester, movie: const TmdbMovie(id: 2, title: 'Arrival'));

    expect(find.byType(Text), findsOneWidget);
    expect(find.text('Arrival'), findsOneWidget);
  });

  testWidgets('the tagline goes before the overview', (tester) async {
    await pumpTexts(tester);
    expect(find.text(_sintel.tagline!), findsOneWidget);
    expect(find.text(_sintel.overview!), findsNothing);

    await pumpTexts(
      tester,
      movie: TmdbMovie(id: 1, title: 'Sintel', overview: _sintel.overview),
    );
    expect(find.text(_sintel.overview!), findsOneWidget);
  });

  testWidgets('a phone on its side leaves the sentence out', (tester) async {
    await pumpTexts(tester, window: const Size(844, 390));

    expect(find.text('Sintel'), findsOneWidget);
    expect(find.textContaining('2010'), findsOneWidget);
    expect(find.text(_sintel.tagline!), findsNothing);
  });

  testWidgets(
    'a long overview is cut so that the button stays on the first screen',
    (tester) async {
      final overview = 'A lonely young woman befriends a dragon. ' * 20;
      await pumpTexts(
        tester,
        movie: TmdbMovie(id: 1, title: 'Sintel', overview: overview),
        window: _desktop,
      );

      final text = tester.renderObject<RenderParagraph>(find.text(overview));
      expect(text.maxLines, 2);
      expect(text.didExceedMaxLines, isTrue);
    },
  );

  testWidgets('texts are centred on a phone and start at the left on a '
      'desktop', (tester) async {
    await pumpTexts(tester);
    expect(
      tester.getCenter(find.text('Sintel')).dx,
      moreOrLessEquals(_phone.width / 2, epsilon: 1),
    );

    await pumpTexts(tester, window: _desktop);
    expect(tester.getTopLeft(find.text('Sintel')).dx, 0);
    expect(tester.getTopLeft(find.text(_sintel.tagline!)).dx, 0);
  });

  for (final window in const [
    Size(320, 640),
    _phone,
    Size(844, 390),
    Size(768, 1024),
    _desktop,
  ]) {
    testWidgets('a long title stays inside a ${window.width.toInt()} dp wide '
        'window and is smaller than a short one', (tester) async {
      await pumpTexts(tester, window: window);
      final short = drawnStyleOf(tester, find.text('Sintel')).fontSize!;

      const title = 'The Extraordinary Adventures of Adele Blanc-Sec';
      await pumpTexts(
        tester,
        movie: const TmdbMovie(id: 3, title: title),
        window: window,
      );

      final text = find.text(title);
      expect(drawnStyleOf(tester, text).fontSize, lessThan(short));
      expect(
        tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
        isFalse,
      );
      expect(tester.getRect(text).right, lessThanOrEqualTo(window.width));
      expect(tester.takeException(), isNull);
    });
  }

  for (final window in const [Size(844, 390), _desktop]) {
    testWidgets('larger text never makes a long title smaller in a '
        '${window.width.toInt()} dp wide window', (tester) async {
      const title = 'The Lord of the Rings: The Fellowship of the Ring';
      var drawnHeight = 0.0;
      for (final scale in const [1.0, 1.3, 1.5, 2.0]) {
        useTextScale(tester, scale);
        await pumpTexts(
          tester,
          movie: const TmdbMovie(id: 3, title: title),
          window: window,
        );
        final text = find.text(title);
        final height = tester.getRect(text).height;

        expect(height, greaterThanOrEqualTo(drawnHeight), reason: '$scale');
        expect(
          tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
          isFalse,
          reason: '$scale',
        );
        drawnHeight = height;
      }
    });
  }
}
