import 'package:filmbuster/l10n/app_localizations.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:filmbuster/presentation/widgets/app_icon_button.dart';
import 'package:filmbuster/presentation/widgets/cinema/cinema_consent_modal.dart';
import 'package:filmbuster/presentation/widgets/glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/contrast.dart';
import '../../support/focus.dart';
import '../../support/inter.dart';
import '../../support/test_view.dart';

const _phone = Size(375, 667);
const _desktop = Size(1280, 900);

void main() {
  setUpAll(loadInter);

  late Future<bool> result;

  Future<void> openConsent(
    WidgetTester tester, {
    Size size = _desktop,
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) async {
    useViewSize(tester, size);
    useTextScale(tester, textScale);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: PrimaryButton(
                onPressed: () => result = showCinemaConsentModal(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  double scrollOffset(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byType(Scrollable),
        ),
      )
      .position
      .pixels;

  Rect panelOf(WidgetTester tester) => tester.getRect(
    find
        .ancestor(
          of: find.text('Before you enter Cinema'),
          matching: find.byType(GlassSurface),
        )
        .first,
  );

  testWidgets('fills the window on a phone', (tester) async {
    await openConsent(tester, size: _phone);

    expect(panelOf(tester), Offset.zero & _phone);
  });

  testWidgets('is a centred dialog on a wide window', (tester) async {
    await openConsent(tester);

    final panel = panelOf(tester);
    expect(panel.width, lessThan(_desktop.width));
    expect(panel.height, lessThan(_desktop.height));
    expect(panel.center, offsetMoreOrLessEquals(_desktop.center(Offset.zero)));
  });

  testWidgets('on a phone Confirm comes first, above Stay', (tester) async {
    await openConsent(tester, size: const Size(390, 844));

    expect(
      tester.getRect(find.byType(AppIconButton)),
      const Rect.fromLTWH(332, 42, 48, 48),
    );
    expect(tester.getTopLeft(find.text('What Cinema does')).dy, 104);
    expect(
      tester.getRect(find.byType(PrimaryButton).last),
      const Rect.fromLTWH(20, 696, 350, 50),
    );
    expect(
      tester.getRect(find.byType(SecondaryButton)),
      const Rect.fromLTWH(20, 758, 350, 50),
    );
  });

  testWidgets('in the dialog Stay is on the left and Confirm on the right', (
    tester,
  ) async {
    await openConsent(tester, size: const Size(1440, 900));

    expect(panelOf(tester), const Rect.fromLTWH(395, 66, 650, 768));
    expect(tester.getTopLeft(find.text('What Cinema does')).dy, 154);
    expect(
      tester.getRect(find.byType(SecondaryButton)),
      const Rect.fromLTWH(427, 756, 226, 50),
    );
    expect(
      tester.getRect(find.byType(PrimaryButton).last),
      const Rect.fromLTWH(735, 756, 278, 50),
    );
  });

  testWidgets('keeps the answers above the system bar', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 60);
    addTearDown(tester.view.resetPadding);
    await openConsent(tester, size: _phone);

    expect(
      tester.getRect(find.byType(SecondaryButton)).bottom,
      lessThanOrEqualTo(_phone.height - 60),
    );
  });

  testWidgets('is opaque in high contrast', (tester) async {
    useAccessibilityFeatures(
      tester,
      const FakeAccessibilityFeatures(highContrast: true),
    );
    await openConsent(tester);

    expect(find.byType(BackdropFilter), findsNothing);
  });

  test('the terms stay readable over a white picture', () {
    final behind = Color.alphaBlend(
      AppColors.scrimModal,
      const Color(0xFFFFFFFF),
    );
    final panel = Color.alphaBlend(GlassTint.dense.color, behind);

    expect(
      contrastRatio(AppColors.textSecondary, panel),
      greaterThanOrEqualTo(4.5),
    );
  });

  for (final (size, scale) in const [
    (Size(844, 390), 2.0),
    (Size(740, 360), 2.0),
    (Size(667, 375), 2.0),
    (Size(375, 667), 3.0),
    (Size(320, 568), 3.0),
  ]) {
    testWidgets('leaves room to read in a ${size.width.toInt()}x'
        '${size.height.toInt()} window at text size $scale', (tester) async {
      await openConsent(tester, size: size, textScale: scale);

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(SingleChildScrollView)).height,
        greaterThan(size.height / 2),
      );

      await tester.scrollUntilVisible(
        find.text('I understand, continue'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('I understand, continue').hitTestable(), findsOneWidget);
    });
  }

  testWidgets('leaves room to read where Android enlarges only small text', (
    tester,
  ) async {
    const window = Size(844, 390);
    useViewSize(tester, window);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const _SmallTextScaler()),
          child: child!,
        ),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showCinemaConsentModal(context),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(SingleChildScrollView)).height,
      greaterThan(window.height / 2),
    );
  });

  testWidgets('keeps the answers in view on a phone on its side', (
    tester,
  ) async {
    await openConsent(tester, size: const Size(844, 390));

    expect(find.text('Stay in Demo').hitTestable(), findsOneWidget);
    expect(find.text('I understand, continue').hitTestable(), findsOneWidget);
  });

  for (final (name, size) in [('page', _phone), ('dialog', _desktop)]) {
    group('on the $name', () {
      testWidgets('initial focus lands on Stay in Demo, so Enter does not '
          'enter Cinema', (tester) async {
        await openConsent(tester, size: size);

        expect(
          focusIsIn(find.widgetWithText(SecondaryButton, 'Stay in Demo')),
          isTrue,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(await result, isFalse);
      });

      testWidgets('only the confirm button gives consent', (tester) async {
        await openConsent(tester, size: size);

        await tester.tap(find.text('I understand, continue'));
        await tester.pumpAndSettle();

        expect(await result, isTrue);
      });

      final refusals = <String, Future<void> Function(WidgetTester)>{
        'Stay in Demo': (tester) => tester.tap(find.text('Stay in Demo')),
        'the close button': (tester) =>
            tester.tap(find.bySemanticsLabel('Close')),
        'Escape': (tester) => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        'Back': (tester) => tester.binding.handlePopRoute(),
      };
      for (final MapEntry(key: way, value: refuse) in refusals.entries) {
        testWidgets('$way refuses consent', (tester) async {
          await openConsent(tester, size: size);

          await refuse(tester);
          await tester.pumpAndSettle();

          expect(find.text('Before you enter Cinema'), findsNothing);
          expect(await result, isFalse);
        });
      }

      testWidgets('the arrow and page keys scroll the terms', (tester) async {
        await openConsent(tester, size: size, textScale: 1.5);
        expect(scrollOffset(tester), 0);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        final afterArrow = scrollOffset(tester);
        expect(afterArrow, greaterThan(0));

        await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
        await tester.pumpAndSettle();
        expect(scrollOffset(tester), greaterThan(afterArrow));

        for (var i = 0; i < 2; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
          await tester.pumpAndSettle();
        }
        expect(scrollOffset(tester), 0);
      });

      testWidgets('at double text size the answers stay in view and the '
          'terms scroll', (tester) async {
        await openConsent(tester, size: size, textScale: 2);

        expect(tester.takeException(), isNull);
        expect(find.text('Stay in Demo').hitTestable(), findsOneWidget);
        expect(
          find.text('I understand, continue').hitTestable(),
          findsOneWidget,
        );

        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();
        expect(scrollOffset(tester), greaterThan(0));
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('a tap outside the dialog refuses consent', (tester) async {
    await openConsent(tester);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(await result, isFalse);
  });

  testWidgets('Tab reaches the confirm button', (tester) async {
    await openConsent(tester);
    final confirm = find.widgetWithText(
      PrimaryButton,
      'I understand, continue',
    );

    for (var i = 0; i < 3 && !focusIsIn(confirm); i++) {
      await pressTab(tester);
    }

    expect(focusIsIn(confirm), isTrue);
  });

  testWidgets('Tab never leaves the dialog', (tester) async {
    await openConsent(tester);
    final panel = find
        .ancestor(
          of: find.text('Before you enter Cinema'),
          matching: find.byType(GlassSurface),
        )
        .first;

    for (var i = 0; i < 7; i++) {
      await pressTab(tester);
      expect(focusIsIn(panel), isTrue, reason: 'after ${i + 1} presses');
    }
  });

  testWidgets('announces the title and every section as headings', (
    tester,
  ) async {
    await openConsent(tester);

    for (final heading in [
      'Before you enter Cinema',
      'What Cinema does',
      'You decide what to play',
      'Filmbuster provides no content',
      'What your server can see',
      'Going back',
    ]) {
      expect(
        tester.getSemantics(find.text(heading)),
        isSemantics(label: heading, isHeader: true),
      );
    }
  });

  testWidgets('speaks Russian in a Russian app', (tester) async {
    await openConsent(tester, locale: const Locale('ru'));

    expect(find.text('Перед входом в Cinema'), findsOneWidget);
    expect(find.text('Понимаю, продолжить'), findsOneWidget);

    await tester.tap(find.text('Остаться в Demo'));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('meets WCAG text contrast', (tester) async {
    await openConsent(tester);

    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('with reduced motion only fades in, briefly', (tester) async {
    reduceMotion(tester);
    await openConsent(tester);
    await tester.tap(find.text('Stay in Demo'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(AppDurations.instant);
    await tester.pump();

    expect(find.text('Stay in Demo').hitTestable(), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}

/// Doubles text up to 20 sp and leaves text of 100 sp as it is, with the
/// growth falling in between.
class _SmallTextScaler extends TextScaler {
  const _SmallTextScaler();

  @override
  double scale(double fontSize) =>
      fontSize * (2 - ((fontSize - 20) / 80).clamp(0, 1));

  @override
  double get textScaleFactor => 2;
}
