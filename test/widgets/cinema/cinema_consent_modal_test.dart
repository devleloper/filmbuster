import 'package:filmbuster/presentation/widgets/cinema/cinema_consent_modal.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/focus.dart';
import '../../support/poppins.dart';
import '../../support/test_view.dart';

void main() {
  setUpAll(loadPoppins);

  Future<Future<bool>> openConsent(
    WidgetTester tester, {
    Size size = const Size(800, 700),
    double textScale = 1.0,
    Locale? locale,
  }) async {
    useViewSize(tester, size);
    useTextScale(tester, textScale);
    late Future<bool> result;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: PrimaryButton(
                onPressed: () {
                  result = showCinemaConsentModal(context, locale: locale);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('initial focus lands on Stay in Demo so Enter does not enter '
      'Cinema', (tester) async {
    final result = await openConsent(tester);

    expect(find.text('Before you enter Cinema'), findsOneWidget);
    expect(
      focusIsIn(find.widgetWithText(SecondaryButton, 'Stay in Demo')),
      isTrue,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('Escape dismisses consent as Stay in Demo', (tester) async {
    final result = await openConsent(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('primary button accepts consent and exposes current version '
      'constant', (tester) async {
    expect(kCinemaConsentVersion, 'cinema-consent-1');
    final result = await openConsent(tester);

    await tester.tap(find.text('I understand, continue'));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
  });

  testWidgets('renders Russian copy for ru locale', (tester) async {
    final result = await openConsent(tester, locale: const Locale('ru'));

    expect(find.text('Перед входом в Cinema'), findsOneWidget);
    expect(find.text('Остаться в Demo'), findsOneWidget);
    expect(find.text('Понимаю, продолжить'), findsOneWidget);

    await tester.tap(find.text('Остаться в Demo'));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('at 375x667 and text scale 2.0 both buttons stay visible and '
      'body scrolls without overflow', (tester) async {
    await openConsent(tester, size: const Size(375, 667), textScale: 2.0);

    expect(tester.takeException(), isNull);
    expect(find.text('Stay in Demo').hitTestable(), findsOneWidget);
    expect(find.text('I understand, continue').hitTestable(), findsOneWidget);

    final scrollable = find.byType(SingleChildScrollView);
    expect(scrollable, findsOneWidget);
    await tester.drag(scrollable, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
