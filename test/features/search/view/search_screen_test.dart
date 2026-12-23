import 'package:filmbuster/core/router/app_router.dart';
import 'package:filmbuster/core/router/app_routes.dart';
import 'package:filmbuster/presentation/widgets/film_card.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../support/app.dart';
import '../../../support/focus.dart';

void main() {
  useDemoDependencies();

  Future<GoRouter> searchForSintel(WidgetTester tester) async {
    final router = buildRouter();
    addTearDown(router.dispose);
    await pumpRouterApp(tester, router);
    router.go(AppRoutes.search);
    await pumpASecond(tester);
    await tester.enterText(find.byType(EditableText), 'sintel');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await pumpASecond(tester);
    return router;
  }

  String queryIn(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).controller.text;

  Future<EditableText> openSearch(WidgetTester tester) async {
    final router = buildRouter();
    addTearDown(router.dispose);
    await pumpRouterApp(tester, router);
    await pumpASecond(tester);
    router.go(AppRoutes.search);
    await pumpASecond(tester);
    return tester.widget<EditableText>(find.byType(EditableText));
  }

  testWidgets(
    'opening Search with a keyboard puts the cursor in the search field',
    (tester) async {
      final field = await openSearch(tester);

      expect(field.focusNode.hasPrimaryFocus, isTrue);
      await unmountApp(tester);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets('opening Search on touch shows films instead of the keyboard', (
    tester,
  ) async {
    final field = await openSearch(tester);

    expect(field.focusNode.hasFocus, isFalse);
    expect(find.byType(MoviePosterCard), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('coming back on touch leaves the keyboard down', (tester) async {
    final router = await searchForSintel(tester);
    FocusManager.instance.primaryFocus?.unfocus();

    await tester.tap(find.byType(FilmCard).first);
    await pumpASecond(tester);
    router.pop();
    await pumpASecond(tester);

    expect(tester.testTextInput.isVisible, isFalse);
    await unmountApp(tester);
  });

  testWidgets(
    'coming back with a keyboard returns focus to the opened result',
    (tester) async {
      final router = await searchForSintel(tester);
      await tester.tap(find.byType(EditableText));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      final openedResult = FocusManager.instance.primaryFocus;

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await pumpASecond(tester);
      router.pop();
      await pumpASecond(tester);

      expect(FocusManager.instance.primaryFocus, same(openedResult));
      await unmountApp(tester);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets('coming back keeps the query and its results', (tester) async {
    final router = await searchForSintel(tester);

    await tester.tap(find.byType(FilmCard).first);
    await pumpASecond(tester);
    expect(find.byType(FilmCard), findsNothing);
    router.pop();
    await pumpASecond(tester);

    expect(queryIn(tester), 'sintel');
    expect(find.byType(FilmCard), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('Escape goes from the results to the query, then out of Search', (
    tester,
  ) async {
    final router = await searchForSintel(tester);
    await tester.tap(find.byType(EditableText));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(focusIsIn(find.byType(FilmCard).first), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.focusNode.hasPrimaryFocus, isTrue);
    expect(queryIn(tester), 'sintel');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await pumpASecond(tester);
    expect(router.routerDelegate.currentConfiguration.uri.path, AppRoutes.home);
    await unmountApp(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
