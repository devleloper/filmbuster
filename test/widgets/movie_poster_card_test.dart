import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/widgets/app_progress_bar.dart';
import 'package:filmbuster/presentation/widgets/focusable_lift_card.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_card.dart';
import 'package:filmbuster/presentation/widgets/no_poster_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/focus.dart';
import '../support/inter.dart';
import '../support/test_view.dart';

const _dune = TmdbMovie(
  id: 1,
  title: 'Dune',
  voteAverage: 8.15,
  releaseDate: '2021-09-15',
  runtime: 155,
);

final _card = find.byType(MoviePosterCard);
final _poster = find.byType(FocusableLiftCard);

Future<void> _pumpCard(
  WidgetTester tester, {
  TmdbMovie movie = _dune,
  VoidCallback? onTap,
  bool showFacts = true,
  double? progress,
  String? progressSemanticLabel,
}) => tester.pumpWidget(
  inApp(
    Center(
      child: MoviePosterCard(
        movie: movie,
        onTap: onTap ?? () {},
        showFacts: showFacts,
        progress: progress,
        progressSemanticLabel: progressSemanticLabel,
      ),
    ),
  ),
);

void main() {
  setUpAll(loadInter);

  testWidgets('is one button named by the title and year', (tester) async {
    await _pumpCard(tester);

    expect(
      tester.getSemantics(_poster),
      isSemantics(label: 'Dune, 2021', isButton: true, hasTapAction: true),
    );
  });

  testWidgets('leaves out the year of a malformed release date', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      movie: const TmdbMovie(id: 1, title: 'Dune', releaseDate: 'soon'),
    );

    expect(tester.getSemantics(_poster), isSemantics(label: 'Dune'));
  });

  testWidgets('a film without a poster is named on the placeholder', (
    tester,
  ) async {
    await _pumpCard(tester);

    expect(
      find.descendant(
        of: find.byType(NoPosterPlaceholder),
        matching: find.text('Dune'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('title, year and length stand below the poster', (tester) async {
    await _pumpCard(tester);

    final poster = tester.getRect(_poster);
    final title = tester.getRect(find.text('Dune').last);
    final facts = tester.getRect(find.text('2021   ·   155 min'));
    expect(title.top, greaterThan(poster.bottom));
    expect(facts.top, greaterThan(title.bottom));
  });

  testWidgets('the facts can be left out', (tester) async {
    await _pumpCard(tester, showFacts: false);

    expect(find.textContaining('2021'), findsNothing);
    expect(find.text('Dune').last, findsOneWidget);
  });

  testWidgets('screen readers meet the title once', (tester) async {
    await _pumpCard(tester);

    expect(find.bySemanticsLabel(RegExp('Dune')), findsOneWidget);
  });

  testWidgets('a tap on the title opens the movie', (tester) async {
    var opened = 0;
    await _pumpCard(tester, onTap: () => opened++);

    await tester.tap(find.text('Dune').last);

    expect(opened, 1);
  });

  testWidgets('a tap and Enter each open the movie once', (tester) async {
    var opened = 0;
    await _pumpCard(tester, onTap: () => opened++);

    await tester.tap(_poster);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);

    expect(opened, 2);
  });

  for (final (name, window) in [
    ('a phone', referencePhone),
    ('a tablet', const Size(800, 1200)),
    ('a desktop', const Size(1440, 900)),
  ]) {
    testWidgets('has the shape of a poster on $name', (tester) async {
      useViewSize(tester, window);
      await _pumpCard(tester);

      final size = tester.getSize(_poster);
      expect(size.width / size.height, closeTo(2 / 3, 0.01));
    });
  }

  testWidgets('the poster keeps its size when the text grows', (tester) async {
    await _pumpCard(tester);
    final regular = tester.getSize(_poster);

    useTextScale(tester, 2);
    await _pumpCard(tester);

    expect(tester.getSize(_poster), regular);
    expect(tester.takeException(), isNull);
  });

  for (final window in [referencePhone, const Size(1440, 900)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('heightOf has room for the longest title in a '
          '${window.width.toInt()} dp wide window at text size $scale', (
        tester,
      ) async {
        useViewSize(tester, window);
        useTextScale(tester, scale);
        await _pumpCard(
          tester,
          movie: const TmdbMovie(
            id: 1,
            title: 'The Assassination of Jesse James by the Coward Robert Ford',
            releaseDate: '2007-09-20',
            runtime: 160,
          ),
        );

        final facts = tester.getRect(find.text('2007   ·   160 min'));
        expect(
          facts.bottom - tester.getRect(_card).top,
          lessThanOrEqualTo(
            MoviePosterCard.heightOf(tester.element(_card)) + 0.01,
          ),
        );
      });
    }
  }

  testWidgets('focus that comes back to a poster out of sight leaves the page '
      'where it is', (tester) async {
    useViewSize(tester, const Size(800, 600));
    final page = ScrollController();
    addTearDown(page.dispose);
    await tester.pumpWidget(
      inApp(
        SingleChildScrollView(
          controller: page,
          child: Column(
            children: [
              const SizedBox(height: 700),
              MoviePosterCard(movie: _dune, onTap: () {}),
              const SizedBox(height: 700),
            ],
          ),
        ),
      ),
    );

    Focus.of(
      tester.element(
        find.descendant(of: _poster, matching: find.byType(ClipRRect)),
      ),
    ).requestFocus();
    await tester.pump();

    expect(focusIsIn(_poster), isTrue);
    expect(page.offset, 0);
  });

  group('watch progress bar', () {
    for (final value in [null, 0.0, 0.019, 0.951, 1.0]) {
      testWidgets('hides the progress bar when progress is $value', (
        tester,
      ) async {
        await _pumpCard(
          tester,
          progress: value,
          progressSemanticLabel: '12 minutes left',
        );

        expect(find.byType(AppProgressBar), findsNothing);
        expect(tester.getSemantics(_poster), isSemantics(label: 'Dune, 2021'));
      });
    }

    for (final value in [0.02, 0.5, 0.95]) {
      testWidgets('shows the progress bar when progress is $value without '
          'changing the card size', (tester) async {
        await _pumpCard(tester);
        final size = tester.getSize(_card);

        await _pumpCard(
          tester,
          progress: value,
          progressSemanticLabel: '12 minutes left',
        );

        expect(find.byType(AppProgressBar), findsOneWidget);
        expect(tester.getSize(_card), size);
        expect(
          tester.getSemantics(_poster),
          isSemantics(label: 'Dune, 2021, 12 minutes left'),
        );
      });
    }
  });
}
