import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/presentation/features/search/bloc/search_cubit.dart';
import 'package:filmbuster/presentation/features/search/layouts/search_layout.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:filmbuster/presentation/widgets/film_card.dart';
import 'package:filmbuster/presentation/widgets/film_row.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_card.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_reel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../support/focus.dart';
import '../../../support/inter.dart';
import '../../../support/mocks.dart';
import '../../../support/opacity.dart';
import '../../../support/test_view.dart';
import '../../../support/text_layout.dart';

final _results = Fixtures.movies(3);

void main() {
  late MockMovieRepository movies;

  setUpAll(loadInter);
  setUp(() => movies = MockMovieRepository());

  Future<SearchCubit> pumpSearch(
    WidgetTester tester, {
    Size size = referencePhone,
    TransitionBuilder? builder,
  }) async {
    useViewSize(tester, size);
    final cubit = SearchCubit(movies);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        builder: builder,
        home: BlocProvider.value(value: cubit, child: const SearchLayout()),
      ),
    );
    return cubit;
  }

  for (final (screen, size, fontSize) in [
    ('a phone', referencePhone, 30.0),
    ('a desktop', const Size(1280, 800), 44.0),
  ]) {
    testWidgets('the heading is $fontSize pt on $screen', (tester) async {
      await pumpSearch(tester, size: size);

      final heading = find.text('Search');
      expect(drawnStyleOf(tester, heading).fontSize, fontSize);
      expect(tester.getSemantics(heading), isSemantics(isHeader: true));
    });
  }

  testWidgets('the heading stays below the status bar', (tester) async {
    const statusBar = 59.0;
    tester.view.padding = const FakeViewPadding(top: statusBar);
    await pumpSearch(tester);

    expect(
      tester.getTopLeft(find.text('Search')).dy,
      greaterThanOrEqualTo(statusBar),
    );
  });

  testWidgets('results appear at once, without an entrance', (tester) async {
    when(() => movies.search('dune')).thenAnswer((_) async => _results);
    final cubit = await pumpSearch(tester);

    await cubit.search('dune');
    await tester.pump();

    expect(find.byType(FilmCard), findsOneWidget);
    final rows = find.byType(FilmRow);
    expect(rows, findsNWidgets(2));
    for (final row in rows.evaluate()) {
      expect(paintedOpacityOf(tester, find.byWidget(row.widget)), 1);
    }
  });

  testWidgets('results scrolled into view show at once, without an entrance', (
    tester,
  ) async {
    when(
      () => movies.search('open'),
    ).thenAnswer((_) async => Fixtures.movies(20));
    final cubit = await pumpSearch(tester);
    await cubit.search('open');
    await tester.pumpAndSettle();

    final list = tester.state<ScrollableState>(
      find
          .ancestor(
            of: find.byType(FilmCard),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    // The end is an estimate until the rows near it are laid out.
    list.position.jumpTo(list.position.maxScrollExtent);
    await tester.pump();
    list.position.jumpTo(list.position.maxScrollExtent);
    await tester.pump();

    final rows = find.byType(FilmRow).hitTestable();
    expect(rows, findsWidgets);
    for (final row in rows.evaluate()) {
      expect(paintedOpacityOf(tester, find.byWidget(row.widget)), 1);
    }
  });

  testWidgets('Clear after an empty answer starts the search over', (
    tester,
  ) async {
    when(() => movies.search(any())).thenAnswer((_) async => []);
    await pumpSearch(tester);
    await tester.enterText(find.byType(EditableText), 'xyz');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('Clear search'));
    await tester.pump();

    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.controller.text, isEmpty);
    expect(field.focusNode.hasPrimaryFocus, isTrue);
    expect(find.text('Enter a film title'), findsOneWidget);
  });

  testWidgets('a media change the results do not use leaves them as they are', (
    tester,
  ) async {
    when(() => movies.search(any())).thenAnswer((_) async => _results);
    final cubit = await pumpSearch(tester);
    await cubit.search('movie');
    await tester.pumpAndSettle();
    final row = tester.widget(find.byType(FilmCard));

    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();

    expect(tester.widget(find.byType(FilmCard)), same(row));
  });

  group('with a remote', () {
    const television = Size(1280, 720);

    Future<SearchCubit> pumpOnTelevision(WidgetTester tester) async {
      when(movies.getPopular).thenAnswer((_) async => Fixtures.movies(6));
      final cubit = await pumpSearch(
        tester,
        size: television,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(navigationMode: NavigationMode.directional),
          child: child!,
        ),
      );
      await cubit.loadSuggestions();
      await tester.pump();
      expect(focusIsIn(find.byType(EditableText)), isTrue);
      return cubit;
    }

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }

    testWidgets('down goes to the suggested films and up comes back', (
      tester,
    ) async {
      await pumpOnTelevision(tester);

      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(focusIsIn(find.byType(MoviePosterReel)), isTrue);

      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(focusIsIn(find.byType(EditableText)), isTrue);
    });

    testWidgets('down goes to Clear search after an empty answer', (
      tester,
    ) async {
      when(() => movies.search(any())).thenAnswer((_) async => []);
      final cubit = await pumpOnTelevision(tester);
      await cubit.search('xyz');
      await tester.pump();

      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(
        focusIsIn(find.widgetWithText(SecondaryButton, 'Clear search')),
        isTrue,
      );

      await press(tester, LogicalKeyboardKey.select);
      expect(focusIsIn(find.byType(EditableText)), isTrue);
      expect(find.byType(MoviePosterCard), findsWidgets);
    });

    testWidgets('down goes to Retry after a failure, then to the films', (
      tester,
    ) async {
      when(() => movies.search(any())).thenThrow(const NetworkFailure());
      final cubit = await pumpOnTelevision(tester);
      await cubit.search('dune');
      await tester.pump();

      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(focusIsIn(find.widgetWithText(SecondaryButton, 'Retry')), isTrue);

      when(() => movies.search(any())).thenAnswer((_) async => _results);
      await press(tester, LogicalKeyboardKey.select);
      await tester.pump();
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(focusIsIn(find.byType(FilmCard)), isTrue);
    });

    testWidgets('down leaves the field when films were found before', (
      tester,
    ) async {
      final cubit = await pumpOnTelevision(tester);
      when(() => movies.search('dune')).thenAnswer((_) async => _results);
      when(() => movies.search('xyz')).thenAnswer((_) async => []);
      when(() => movies.search('down')).thenThrow(const NetworkFailure());

      for (final (query, button) in const [
        ('xyz', 'Clear search'),
        ('down', 'Retry'),
      ]) {
        await cubit.search('dune');
        await tester.pump();
        expect(find.byType(FilmCard), findsWidgets);
        await cubit.search(query);
        await tester.pump();

        await press(tester, LogicalKeyboardKey.arrowDown);
        expect(
          focusIsIn(find.widgetWithText(SecondaryButton, button)),
          isTrue,
          reason: query,
        );
        await press(tester, LogicalKeyboardKey.arrowUp);
        expect(focusIsIn(find.byType(EditableText)), isTrue);
      }

      await cubit.search('');
      await tester.pump();
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(focusIsIn(find.byType(MoviePosterReel)), isTrue);
    });

    testWidgets('down from Find goes to the suggested films', (tester) async {
      await pumpOnTelevision(tester);

      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(focusIsIn(find.widgetWithText(PrimaryButton, 'Find')), isTrue);

      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(focusIsIn(find.byType(MoviePosterReel)), isTrue);
    });
  });

  group('typing on a phone', () {
    Future<void> openKeyboard(WidgetTester tester) async {
      await tester.tap(find.byType(EditableText));
      await tester.pump();
    }

    testWidgets('keeps the top match as a big card while typing on a phone', (
      tester,
    ) async {
      when(() => movies.search(any())).thenAnswer((_) async => _results);
      final cubit = await pumpSearch(tester);
      await cubit.search('movie');
      await tester.pump();
      expect(find.byType(FilmCard), findsOneWidget);

      await openKeyboard(tester);

      expect(find.byType(FilmCard), findsOneWidget);
      expect(find.byType(FilmRow), findsNWidgets(2));
    });

    testWidgets('Cancel goes back to the films and the query they answer', (
      tester,
    ) async {
      when(() => movies.search(any())).thenAnswer((_) async => _results);
      final cubit = await pumpSearch(tester);
      await cubit.search('movie');
      await openKeyboard(tester);
      await tester.enterText(find.byType(EditableText), 'something else');

      await tester.tap(find.text('Cancel'));
      await tester.pump();

      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, 'movie');
      expect(field.focusNode.hasFocus, isFalse);
      expect(find.text('Cancel'), findsNothing);
      expect(find.byType(FilmCard), findsOneWidget);
      verify(() => movies.search(any())).called(1);
    });

    testWidgets('Cancel before a search empties the field', (tester) async {
      await pumpSearch(tester);
      await openKeyboard(tester);
      await tester.enterText(find.byType(EditableText), 'dun');

      await tester.tap(find.text('Cancel'));
      await tester.pump();

      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, isEmpty);
    });
  });
}
