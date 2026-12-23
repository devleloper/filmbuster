import 'package:cached_network_image/cached_network_image.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/l10n/app_localizations.dart';
import 'package:filmbuster/presentation/features/home/widgets/film_showcase.dart';
import 'package:filmbuster/presentation/features/home/widgets/showcase_texts.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:filmbuster/presentation/widgets/page_indicator.dart';
import 'package:filmbuster/presentation/widgets/still/film_still.dart';
import 'package:filmbuster/presentation/widgets/still/still_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/disk_assets.dart';
import '../../../support/focus.dart';
import '../../../support/inter.dart';
import '../../../support/mocks.dart';
import '../../../support/opacity.dart';
import '../../../support/test_view.dart';

final _movies = Fixtures.movies(3);

const _phone = Size(390, 844);
const _desktop = Size(1440, 900);

/// Runs the change from one film to the next to its end.
Future<void> _finishMove(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(AppDurations.artwork);
}

Future<void> _waitForAutoplay(WidgetTester tester) async {
  await tester.pump(AppDurations.showcaseInterval);
  await _finishMove(tester);
}

int _shownFilm(WidgetTester tester) =>
    tester.widget<PageIndicator>(find.byType(PageIndicator)).currentIndex;

Finder _openButton(String title) => find.bySemanticsLabel('Open $title');

/// The large title of a film, as opposed to the one on the next film's card.
Finder _titleOf(String title) =>
    find.descendant(of: find.byType(ShowcaseTexts), matching: find.text(title));

List<String?> _picturesOf(WidgetTester tester) => [
  for (final picture in tester.widgetList<StillPicture>(
    find.byType(StillPicture),
  ))
    picture.path,
];

double _opacityOfNextPicture(WidgetTester tester) =>
    paintedOpacityOf(tester, find.byType(StillPicture).last);

void main() {
  late List<String> opened;

  setUpAll(loadInter);
  setUp(() => opened = []);

  Future<void> pumpShowcase(
    WidgetTester tester, {
    Size window = _phone,
    List<TmdbMovie>? movies,
    Locale locale = const Locale('en'),
    Widget Function(Widget showcase)? around,
  }) async {
    useViewSize(tester, window);
    final showcase = SingleChildScrollView(
      child: FilmShowcase(
        movies: movies ?? _movies,
        header: const SizedBox(width: double.infinity, height: 76),
        onMovieTap: (movie) => opened.add(movie.title),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: around?.call(showcase) ?? showcase),
      ),
    );
    await tester.pump();
    addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
  }

  testWidgets('the next film comes on its own', (tester) async {
    await pumpShowcase(tester);
    await tester.pump(
      AppDurations.showcaseInterval - const Duration(milliseconds: 100),
    );
    expect(_shownFilm(tester), 0);

    await tester.pump(const Duration(milliseconds: 100));
    await _finishMove(tester);

    expect(_shownFilm(tester), 1);
    expect(paintedOpacityOf(tester, _titleOf('Open movie 2')), 1);
    expect(_titleOf('Open movie 1'), findsNothing);
  });

  testWidgets('after the last film the first one comes again', (tester) async {
    await pumpShowcase(tester);

    for (final shown in [1, 2, 0, 1]) {
      await _waitForAutoplay(tester);
      expect(_shownFilm(tester), shown);
    }
  });

  for (final window in const [
    Size(650, 900),
    Size(768, 1024),
    Size(1000, 800),
  ]) {
    testWidgets('the fade reaches the end of the text at ${window.width}', (
      tester,
    ) async {
      const text =
          'A long sentence about the film that takes the whole width there is '
          'beside its still, and then goes on for one more line of text.';
      await pumpShowcase(
        tester,
        window: window,
        movies: const [
          TmdbMovie(
            id: 1,
            title: 'Film',
            backdropPath: '/a.jpg',
            overview: text,
          ),
        ],
      );

      final still = tester.widget<StillPicture>(find.byType(StillPicture));
      expect(
        still.textEnd,
        greaterThanOrEqualTo(tester.getRect(find.text(text)).right),
      );
    });
  }

  testWidgets('one button opens the shown film', (tester) async {
    await pumpShowcase(tester);
    expect(find.byType(PrimaryButton), findsOneWidget);

    await tester.tap(find.byType(PrimaryButton));
    await _waitForAutoplay(tester);
    await tester.tap(find.byType(PrimaryButton));

    expect(opened, ['Open movie 1', 'Open movie 2']);
  });

  for (final (name, window) in [('a phone', _phone), ('a desktop', _desktop)]) {
    testWidgets('the picture and the title open the film on $name', (
      tester,
    ) async {
      await pumpShowcase(tester, window: window);

      await tester.tap(_titleOf('Open movie 1'));
      await tester.tapAt(Offset(window.width * 0.7, 200));

      expect(opened, ['Open movie 1', 'Open movie 1']);
      expect(_shownFilm(tester), 0);
    });
  }

  testWidgets('the card of the next film shows it without opening', (
    tester,
  ) async {
    await pumpShowcase(tester, window: _desktop);

    await tester.tap(find.bySemanticsLabel('Show Open movie 2'));
    await _finishMove(tester);

    expect(opened, isEmpty);
    expect(_shownFilm(tester), 1);
    expect(_openButton('Open movie 2'), findsOneWidget);
    expect(find.bySemanticsLabel('Show Open movie 3'), findsOneWidget);
  });

  for (final (name, window) in [
    ('a phone', _phone),
    ('a phone on its side', const Size(844, 390)),
    ('a desktop', _desktop),
  ]) {
    testWidgets('the arrows go both ways and round on $name', (tester) async {
      await pumpShowcase(tester, window: window);

      for (final (arrow, shown) in [
        ('Previous film', 2),
        ('Next film', 0),
        ('Next film', 1),
      ]) {
        await tester.tap(find.bySemanticsLabel(arrow));
        await _finishMove(tester);
        expect(_shownFilm(tester), shown, reason: arrow);
      }
      expect(opened, isEmpty);
    });
  }

  testWidgets('a dot shows its film', (tester) async {
    await pumpShowcase(tester);
    final dots = tester.getRect(find.byType(PageIndicator));

    await tester.tapAt(dots.centerRight - const Offset(12, 0));
    await _finishMove(tester);

    expect(_shownFilm(tester), 2);
    expect(_openButton('Open movie 3'), findsOneWidget);
  });

  testWidgets('a dot goes to its film the shorter way round', (tester) async {
    await pumpShowcase(tester, movies: Fixtures.movies(6));
    final dots = tester.getRect(find.byType(PageIndicator));

    await tester.tapAt(dots.centerRight - const Offset(12, 0));
    await tester.pump();
    await tester.pump(AppDurations.artwork ~/ 8);

    expect(_titleOf('Open movie 1'), findsOneWidget);
    expect(_titleOf('Open movie 6'), findsOneWidget);
    expect(find.byType(ShowcaseTexts), findsNWidgets(2));
  });

  testWidgets('the pictures of the two films blend while the film changes', (
    tester,
  ) async {
    const sintel = 'asset:assets/demo/images/sintel-backdrop.webp';
    const spring = 'asset:assets/demo/images/spring-backdrop.webp';
    await pumpShowcase(
      tester,
      movies: const [
        TmdbMovie(id: 1, title: 'Sintel', backdropPath: sintel),
        TmdbMovie(id: 2, title: 'Spring', backdropPath: spring),
      ],
    );
    expect(_picturesOf(tester), [sintel, spring]);
    expect(_opacityOfNextPicture(tester), 0);

    await tester.tap(find.bySemanticsLabel('Next film'));
    await tester.pump();
    await tester.pump(AppDurations.artwork ~/ 8);

    expect(_picturesOf(tester), [sintel, spring]);
    expect(_opacityOfNextPicture(tester), allOf(greaterThan(0), lessThan(1)));

    await _finishMove(tester);
    expect(_picturesOf(tester), [spring, sintel]);
    expect(_opacityOfNextPicture(tester), 0);
  });

  testWidgets('the still of the next film loads before it is shown', (
    tester,
  ) async {
    await pumpShowcase(
      tester,
      movies: const [
        TmdbMovie(id: 1, title: 'Dune', backdropPath: '/dune.jpg'),
        TmdbMovie(id: 2, title: 'Arrival', backdropPath: '/arrival.jpg'),
        TmdbMovie(id: 3, title: 'Sicario', backdropPath: '/sicario.jpg'),
      ],
    );
    List<String> loading() => [
      for (final image in tester.widgetList<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      ))
        image.imageUrl.split('/').last,
    ];
    expect(loading(), ['dune.jpg', 'arrival.jpg']);

    await _waitForAutoplay(tester);

    expect(loading(), ['arrival.jpg', 'sicario.jpg']);
    await unmountApp(tester);
  });

  testWidgets('the light takes its colour from the film that comes in', (
    tester,
  ) async {
    const sintel = 'asset:assets/demo/images/sintel-poster.webp';
    const spring = 'asset:assets/demo/images/spring-poster.webp';
    await pumpShowcase(
      tester,
      movies: const [
        TmdbMovie(id: 1, title: 'Sintel', posterPath: sintel),
        TmdbMovie(id: 2, title: 'Spring', posterPath: spring),
      ],
    );
    String? litBy() => tester.widget<FilmStill>(find.byType(FilmStill)).poster;
    expect(litBy(), sintel);

    await tester.tap(find.bySemanticsLabel('Next film'));
    await tester.pump();

    expect(litBy(), spring);
  });

  testWidgets('films without a picture change like the others', (tester) async {
    await pumpShowcase(tester);

    await _waitForAutoplay(tester);

    expect(find.byType(Image), findsNothing);
    expect(_shownFilm(tester), 1);
    expect(tester.takeException(), isNull);
  });

  group('a screen reader', () {
    testWidgets('steps through the films', (tester) async {
      await pumpShowcase(tester);
      final position = tester.getSemantics(
        find.bySemanticsLabel('Featured film'),
      );
      expect(position.value, '1 of 3');

      tester.binding.performSemanticsAction(
        SemanticsActionEvent(
          type: SemanticsAction.increase,
          nodeId: position.id,
          viewId: tester.view.viewId,
        ),
      );
      await _finishMove(tester);

      expect(
        tester.getSemantics(find.bySemanticsLabel('Featured film')).value,
        '2 of 3',
      );
    });

    testWidgets('does not meet the film that is going out', (tester) async {
      await pumpShowcase(tester);

      await tester.tap(find.bySemanticsLabel('Next film'));
      await tester.pump();
      await tester.pump(AppDurations.artwork ~/ 8);

      expect(
        paintedOpacityOf(tester, _titleOf('Open movie 1')),
        greaterThan(0),
      );
      expect(find.semantics.byLabel('Open movie 1'), findsNothing);
      expect(find.semantics.byLabel('Open Open movie 2'), findsOne);

      await _finishMove(tester);
      expect(find.semantics.byLabel('Open movie 2'), findsOne);
    });

    testWidgets('finds one button per action', (tester) async {
      await pumpShowcase(tester, window: _desktop);

      expect(
        tester.getSemantics(_openButton('Open movie 1')),
        isSemantics(isButton: true, hasTapAction: true),
      );
      expect(find.bySemanticsLabel(RegExp('^Open Open')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Show Open')), findsOneWidget);
    });
  });

  group('dragging', () {
    testWidgets('a flick shows the next film', (tester) async {
      await pumpShowcase(tester);

      await tester.flingFrom(
        const Offset(300, 200),
        const Offset(-80, 0),
        1000,
      );
      await _finishMove(tester);

      expect(_shownFilm(tester), 1);
      expect(opened, isEmpty);
    });

    testWidgets('a flick back from the first film shows the last one', (
      tester,
    ) async {
      await pumpShowcase(tester);

      await tester.flingFrom(const Offset(100, 200), const Offset(80, 0), 1000);
      await _finishMove(tester);

      expect(_shownFilm(tester), 2);
    });

    Future<TestGesture> dragSlowly(
      WidgetTester tester, {
      required int steps,
    }) async {
      final finger = await tester.startGesture(const Offset(350, 200));
      for (var i = 0; i < steps; i++) {
        await finger.moveBy(
          const Offset(-20, 0),
          timeStamp: Duration(milliseconds: 100 * i),
        );
      }
      await tester.pump();
      return finger;
    }

    testWidgets('a slow short drag springs back', (tester) async {
      await pumpShowcase(tester);
      final title = tester.getCenter(_titleOf('Open movie 1')).dx;

      final finger = await dragSlowly(tester, steps: 6);
      expect(
        tester.getCenter(_titleOf('Open movie 1')).dx,
        lessThan(title - 10),
      );

      await finger.up(timeStamp: const Duration(seconds: 2));
      await _finishMove(tester);

      expect(_shownFilm(tester), 0);
      expect(
        tester.getCenter(_titleOf('Open movie 1')).dx,
        moreOrLessEquals(title),
      );
    });

    testWidgets('a slow drag past the middle shows the next film', (
      tester,
    ) async {
      await pumpShowcase(tester);

      final finger = await dragSlowly(tester, steps: 14);
      await finger.up(timeStamp: const Duration(seconds: 2));
      await _finishMove(tester);

      expect(_shownFilm(tester), 1);
      expect(opened, isEmpty);
    });

    testWidgets('a held film stays until it is let go', (tester) async {
      await pumpShowcase(tester);
      final finger = await tester.startGesture(const Offset(300, 200));
      await finger.moveBy(const Offset(-40, 0));

      await tester.pump(AppDurations.showcaseInterval * 2);
      expect(_shownFilm(tester), 0);

      await finger.up();
      await _finishMove(tester);
      await _waitForAutoplay(tester);
      expect(_shownFilm(tester), 1);
    });
  });

  group('the films stay put', () {
    testWidgets('after the pause button, until play is pressed', (
      tester,
    ) async {
      await pumpShowcase(tester);

      await tester.tap(find.bySemanticsLabel('Pause featured films'));
      await tester.pump();
      await _waitForAutoplay(tester);
      expect(_shownFilm(tester), 0);

      await tester.tap(find.bySemanticsLabel('Play featured films'));
      await tester.pump();
      await _waitForAutoplay(tester);
      expect(_shownFilm(tester), 1);
      expect(find.bySemanticsLabel('Pause featured films'), findsOneWidget);
    });

    testWidgets('once paused, also after an arrow, a new window size and a '
        'reloaded catalogue', (tester) async {
      await pumpShowcase(tester);
      await tester.tap(find.bySemanticsLabel('Pause featured films'));
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('Next film'));
      await _finishMove(tester);
      await _waitForAutoplay(tester);
      expect(_shownFilm(tester), 1);

      await pumpShowcase(tester, window: _desktop, movies: Fixtures.movies(4));
      await _waitForAutoplay(tester);
      expect(_shownFilm(tester), 1);
      expect(find.bySemanticsLabel('Play featured films'), findsOneWidget);
    });

    testWidgets('with reduced motion, and need no pause button', (
      tester,
    ) async {
      reduceMotion(tester);
      await pumpShowcase(tester);

      await _waitForAutoplay(tester);

      expect(_shownFilm(tester), 0);
      expect(find.bySemanticsLabel('Pause featured films'), findsNothing);
    });

    testWidgets('while a screen reader navigates', (tester) async {
      useAccessibilityFeatures(
        tester,
        const FakeAccessibilityFeatures(accessibleNavigation: true),
      );
      await pumpShowcase(tester);

      await _waitForAutoplay(tester);

      expect(_shownFilm(tester), 0);
    });

    testWidgets('while another screen covers them', (tester) async {
      await pumpShowcase(tester);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const Text('Film page')),
      );
      await pumpASecond(tester);

      await tester.pump(AppDurations.showcaseInterval * 2);
      navigator.pop();
      await pumpASecond(tester);
      expect(_shownFilm(tester), 0);

      await _waitForAutoplay(tester);
      expect(_shownFilm(tester), 1);
    });
  });

  testWidgets('choosing a film starts its time anew', (tester) async {
    await pumpShowcase(tester);
    await tester.pump(AppDurations.showcaseInterval ~/ 2);

    await tester.tap(find.bySemanticsLabel('Next film'));
    await tester.pump(AppDurations.showcaseInterval ~/ 2);
    await _finishMove(tester);
    expect(_shownFilm(tester), 1);

    await tester.pump(AppDurations.showcaseInterval ~/ 2);
    await _finishMove(tester);
    expect(_shownFilm(tester), 2);
  });

  testWidgets('with reduced motion a chosen film is there at once', (
    tester,
  ) async {
    reduceMotion(tester);
    await pumpShowcase(tester);

    await tester.tap(find.bySemanticsLabel('Next film'));
    await tester.pump();

    expect(paintedOpacityOf(tester, _titleOf('Open movie 2')), 1);
    expect(_titleOf('Open movie 1'), findsNothing);
  });

  testWidgets('resizing the window keeps the film', (tester) async {
    await pumpShowcase(tester, window: _desktop);
    await tester.tap(find.bySemanticsLabel('Next film'));
    await _finishMove(tester);

    for (final size in const [Size(768, 1024), _phone, _desktop]) {
      tester.view.physicalSize = size;
      await tester.pump();

      expect(_shownFilm(tester), 1, reason: '$size');
      expect(_openButton('Open movie 2'), findsOneWidget);
    }
  });

  testWidgets('a reloaded catalogue keeps the film that is shown', (
    tester,
  ) async {
    await pumpShowcase(tester, movies: Fixtures.movies(4));
    await _waitForAutoplay(tester);

    await pumpShowcase(tester, movies: Fixtures.movies(4).reversed.toList());
    expect(_shownFilm(tester), 2);
    expect(_openButton('Open movie 2'), findsOneWidget);

    await pumpShowcase(tester, movies: [_movies.last, _movies.first]);
    expect(_shownFilm(tester), 0);
    expect(_openButton('Open movie 3'), findsOneWidget);
  });

  testWidgets('a single film stands still without controls', (tester) async {
    await pumpShowcase(tester, movies: [_movies.first], window: _desktop);

    await tester.pump(AppDurations.showcaseInterval * 2);

    expect(find.byType(ShowcaseTexts), findsOneWidget);
    expect(find.byType(PageIndicator), findsNothing);
    expect(find.bySemanticsLabel('Next film'), findsNothing);
    await tester.tap(_openButton('Open movie 1'));
    expect(opened, ['Open movie 1']);
  });

  testWidgets('a single film does not follow the finger', (tester) async {
    await pumpShowcase(tester, movies: [_movies.first]);
    final title = tester.getRect(_titleOf('Open movie 1'));

    final finger = await tester.startGesture(const Offset(350, 200));
    for (var i = 0; i < 7; i++) {
      await finger.moveBy(const Offset(-20, 0));
    }
    await tester.pump();
    expect(find.byType(ShowcaseTexts), findsOneWidget);
    expect(tester.getRect(_titleOf('Open movie 1')), title);

    await finger.up();
    await tester.pump();
    await tester.pump(AppDurations.artwork ~/ 4);
    expect(find.byType(ShowcaseTexts), findsOneWidget);
  });

  testWidgets('a catalogue reduced to one film stands still', (tester) async {
    await pumpShowcase(tester);
    await pumpShowcase(tester, movies: [_movies.first]);
    final title = tester.getRect(_titleOf('Open movie 1'));

    await tester.pump(AppDurations.showcaseInterval);
    await tester.pump();
    await tester.pump(AppDurations.artwork ~/ 4);

    expect(tester.getRect(_titleOf('Open movie 1')), title);
  });

  testWidgets('a catalogue that grows past one film starts to change', (
    tester,
  ) async {
    await pumpShowcase(tester, movies: [_movies.first]);
    await pumpShowcase(tester);
    expect(find.bySemanticsLabel('Pause featured films'), findsOneWidget);

    await _waitForAutoplay(tester);

    expect(_shownFilm(tester), 1);
  });

  group('keyboard and D-pad', () {
    testWidgets(
      'the arrows change the film and the focus stays on the button',
      (tester) async {
        await pumpShowcase(tester, window: _desktop);
        await pressTab(tester);
        expect(focusIsIn(_openButton('Open movie 1')), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await _finishMove(tester);
        expect(focusIsIn(_openButton('Open movie 2')), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(opened, ['Open movie 2']);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await _finishMove(tester);
        expect(focusIsIn(_openButton('Open movie 1')), isTrue);
      },
    );

    testWidgets('the left arrow leaves the first film for what is beside it', (
      tester,
    ) async {
      final beside = FocusNode();
      addTearDown(beside.dispose);
      await pumpShowcase(
        tester,
        window: _desktop,
        around: (showcase) => Stack(
          children: [
            showcase,
            Positioned(
              left: 0,
              top: 300,
              child: TextButton(
                focusNode: beside,
                onPressed: () {},
                child: const Text('Rail'),
              ),
            ),
          ],
        ),
      );
      Focus.of(tester.element(find.text('Details'))).requestFocus();
      await tester.pump();
      expect(focusIsIn(find.byType(PrimaryButton)), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await _finishMove(tester);

      expect(_shownFilm(tester), 0);
      expect(beside.hasFocus, isTrue);
    });

    for (final (name, window) in [
      ('a phone', _phone),
      ('a desktop', _desktop),
    ]) {
      testWidgets('Tab visits the film and the pause button only on $name', (
        tester,
      ) async {
        await pumpShowcase(tester, window: window);

        await pressTab(tester);
        expect(focusIsIn(find.byType(PrimaryButton)), isTrue);
        await pressTab(tester);
        expect(
          focusIsIn(find.bySemanticsLabel('Pause featured films')),
          isTrue,
        );
        await pressTab(tester);
        expect(focusIsIn(find.byType(PrimaryButton)), isTrue);
      });
    }
  });

  for (final (name, window) in [('a phone', _phone), ('a desktop', _desktop)]) {
    testWidgets('the controls are large enough to tap on $name', (
      tester,
    ) async {
      await pumpShowcase(tester, window: window);

      for (final label in [
        'Open Open movie 1',
        'Pause featured films',
        'Previous film',
        'Next film',
        'Featured film',
      ]) {
        final size = tester.getSize(find.bySemanticsLabel(label));
        expect(size.height, greaterThanOrEqualTo(48), reason: label);
        expect(size.width, greaterThanOrEqualTo(48), reason: label);
      }
    });
  }

  for (final locale in AppLocalizations.supportedLocales) {
    for (final window in const [
      Size(360, 800),
      _phone,
      Size(844, 390),
      Size(768, 1024),
      Size(1280, 720),
      _desktop,
      Size(1920, 1080),
    ]) {
      testWidgets('the texts and the button stay in place while the bundled '
          'films change in a ${window.width.toInt()}x${window.height.toInt()} '
          'window (${locale.languageCode})', (tester) async {
        reduceMotion(tester);
        final catalog = bundledCatalogContents();
        final films = [
          for (final id in catalog.showcase)
            catalog.movie(id, languageCode: locale.languageCode)!.toSummary(),
        ];
        await pumpShowcase(
          tester,
          window: window,
          locale: locale,
          movies: films,
        );

        final places = <String, (double, double)>{};
        for (final film in films) {
          final description = find.text(film.tagline ?? film.overview!);
          if (description.evaluate().isNotEmpty) {
            expect(
              tester
                  .renderObject<RenderParagraph>(description)
                  .didExceedMaxLines,
              isFalse,
              reason: film.title,
            );
          }
          places[film.title] = (
            tester.getTopLeft(find.byType(ShowcaseTexts)).dy,
            tester.getTopLeft(find.byType(PrimaryButton)).dy,
          );
          await tester.tap(find.byIcon(Icons.chevron_right));
          await tester.pump();
        }

        expect(places.values.toSet(), hasLength(1), reason: '$places');
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final window in const [_phone, Size(768, 1024), _desktop]) {
    testWidgets('the button stays in place when a film has no description in a '
        '${window.width.toInt()}x${window.height.toInt()} window', (
      tester,
    ) async {
      reduceMotion(tester);
      await pumpShowcase(
        tester,
        window: window,
        movies: const [
          TmdbMovie(id: 1, title: 'Dune', tagline: 'Beyond fear.'),
          TmdbMovie(id: 2, title: 'Arrival'),
        ],
      );
      final described = tester.getTopLeft(find.byType(PrimaryButton));

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pump();

      expect(tester.getTopLeft(find.byType(PrimaryButton)).dy, described.dy);
    });
  }

  for (final window in const [
    Size(768, 1024),
    Size(844, 390),
    Size(1024, 768),
    Size(1280, 720),
    _desktop,
    Size(1920, 1080),
  ]) {
    testWidgets('a long title leaves the button and the end of the showcase in '
        'place in a ${window.width.toInt()}x${window.height.toInt()} window', (
      tester,
    ) async {
      reduceMotion(tester);
      const long = 'The Lord of the Rings: The Fellowship of the Ring';
      const longer =
          'Dr. Strangelove or: How I Learned to Stop Worrying and Love the '
          'Bomb';
      await pumpShowcase(
        tester,
        window: window,
        movies: const [
          TmdbMovie(id: 1, title: 'Dune', releaseDate: '2021-09-15'),
          TmdbMovie(id: 2, title: long, releaseDate: '2001-12-18'),
          TmdbMovie(id: 3, title: longer, releaseDate: '1964-01-29'),
          TmdbMovie(id: 4, title: 'Arrival'),
        ],
      );
      (double, double, double) places() => (
        tester.getTopLeft(find.byType(PrimaryButton)).dy,
        tester.getTopLeft(find.byType(PageIndicator)).dy,
        tester.getSize(find.byType(FilmShowcase)).height,
      );
      final short = places();

      for (final title in [long, longer, 'Arrival']) {
        await tester.tap(find.bySemanticsLabel('Next film'));
        await tester.pump();

        expect(places(), short, reason: title);
        expect(
          tester
              .renderObject<RenderParagraph>(_titleOf(title))
              .didExceedMaxLines,
          isFalse,
          reason: title,
        );
      }
    });
  }

  group('twenty films', () {
    final films = Fixtures.movies(20);

    for (final width in const [
      320.0,
      360.0,
      390.0,
      600.0,
      650.0,
      660.0,
      768.0,
      820.0,
      1000.0,
      1280.0,
      1920.0,
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('keep every control inside a ${width.toInt()} dp wide '
            'window at text size $scale', (tester) async {
          useTextScale(tester, scale);
          await pumpShowcase(tester, window: Size(width, 1000), movies: films);

          expect(tester.takeException(), isNull);
          for (final label in [
            'Open Open movie 1',
            'Featured film',
            'Pause featured films',
            'Previous film',
            'Next film',
          ]) {
            final control = tester.getRect(find.bySemanticsLabel(label));
            expect(control.left, greaterThanOrEqualTo(0), reason: label);
            expect(control.right, lessThanOrEqualTo(width), reason: label);
            expect(control.width, greaterThanOrEqualTo(48), reason: label);
            expect(control.height, greaterThanOrEqualTo(48), reason: label);
          }
          expect(
            tester.getSize(find.byType(PageIndicator)).height,
            greaterThanOrEqualTo(48),
          );
          expect(
            tester.getRect(find.bySemanticsLabel('Pause featured films')).right,
            lessThanOrEqualTo(
              width < 650
                  ? width
                  : tester.getRect(find.bySemanticsLabel('Previous film')).left,
            ),
          );
        });
      }
    }

    testWidgets('are all reached through the dots and named by position', (
      tester,
    ) async {
      await pumpShowcase(tester, movies: films);
      final dots = find.byType(PageIndicator);
      String position() =>
          tester.getSemantics(find.bySemanticsLabel('Featured film')).value;
      expect(position(), '1 of 20');

      await tester.tapAt(
        tester.getRect(dots).centerRight - const Offset(12, 0),
      );
      await _finishMove(tester);
      expect(position(), '7 of 20');

      await tester.tap(find.bySemanticsLabel('Next film'));
      await _finishMove(tester);
      expect(position(), '8 of 20');

      await tester.tapAt(
        tester.getRect(dots).centerRight - const Offset(12, 0),
      );
      await _finishMove(tester);
      expect(position(), '14 of 20');

      await tester.tap(find.bySemanticsLabel('Next film'));
      await _finishMove(tester);
      await tester.tapAt(
        tester.getRect(dots).centerRight - const Offset(12, 0),
      );
      await _finishMove(tester);
      expect(position(), '20 of 20');
      expect(_openButton('Open movie 20'), findsOneWidget);
    });

    testWidgets('are stepped through by a screen reader, round the end', (
      tester,
    ) async {
      await pumpShowcase(tester, movies: films);
      final position = find.semantics.byLabel('Featured film');
      expect(position, findsOne);

      tester.semantics.decrease(position);
      await _finishMove(tester);
      expect(_openButton('Open movie 20'), findsOneWidget);

      tester.semantics.increase(position);
      await _finishMove(tester);
      expect(_openButton('Open movie 1'), findsOneWidget);
    });
  });

  for (final width in [320.0, 360.0, 390.0, 768.0, 844.0, 1280.0, 1440.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('long texts fit a ${width.toInt()} dp wide window at text '
          'size $scale', (tester) async {
        useTextScale(tester, scale);

        await pumpShowcase(
          tester,
          window: Size(width, width == 844 ? 390 : 720),
          movies: [
            for (final movie in _movies)
              TmdbMovie(
                id: movie.id,
                title: 'The Extraordinary Adventures of ${movie.title}',
                releaseDate: '2010-09-30',
                runtime: 115,
                genres: const ['Science Fiction'],
                studio: 'The Extraordinary Studio of Moving Pictures',
                overview: 'A lonely young woman befriends a dragon. ' * 10,
              ),
          ],
        );

        expect(tester.takeException(), isNull);
        final button = tester.getRect(find.byType(PrimaryButton));
        expect(button.left, greaterThanOrEqualTo(0));
        expect(button.right, lessThanOrEqualTo(width));
        expect(
          button.top,
          greaterThanOrEqualTo(
            tester.getRect(find.byType(ShowcaseTexts)).bottom,
          ),
        );
      });
    }
  }
}
