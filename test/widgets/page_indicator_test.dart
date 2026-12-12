import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_focusable.dart';
import 'package:filmbuster/presentation/widgets/page_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_view.dart';

Future<List<int>> _pump(
  WidgetTester tester, {
  int count = 6,
  int currentIndex = 0,
  double width = 400,
}) async {
  final selected = <int>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Center(
        child: SizedBox(
          width: width,
          child: PageIndicator(
            count: count,
            currentIndex: currentIndex,
            onSelected: selected.add,
          ),
        ),
      ),
    ),
  );
  return selected;
}

Finder get _dots => find.descendant(
  of: find.byType(PageIndicator),
  matching: find.byType(AppFocusable),
);

Color _dotColor(WidgetTester tester, int index) {
  final dot = find.descendant(
    of: _dots.at(index),
    matching: find.byType(AnimatedContainer),
  );
  final decoration =
      tester.widget<AnimatedContainer>(dot).decoration! as BoxDecoration;
  return decoration.color!;
}

double _contrast(Color foreground, Color background) {
  final composited = Color.alphaBlend(foreground, background);
  final a = composited.computeLuminance();
  final b = background.computeLuminance();
  final (lighter, darker) = a > b ? (a, b) : (b, a);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  testWidgets('every dot is a 48 dp target when the row fits', (tester) async {
    await _pump(tester);

    expect(_dots, findsNWidgets(6));
    for (var i = 0; i < 6; i++) {
      expect(tester.getSize(_dots.at(i)), const Size.square(48));
    }
  });

  testWidgets('dots shrink to share a narrow row but stay 24 dp or more', (
    tester,
  ) async {
    await _pump(tester, count: 10, width: 300);

    expect(tester.getSize(_dots.first), const Size.square(30));
  });

  testWidgets('dots wrap rather than shrink below 24 dp', (tester) async {
    await _pump(tester, count: 20, width: 300);

    expect(tester.getSize(_dots.first), const Size.square(24));
    expect(
      tester.getTopLeft(_dots.last).dy,
      greaterThan(tester.getTopLeft(_dots.first).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('active and inactive dots clear 3:1 against the page', (
    tester,
  ) async {
    await _pump(tester, currentIndex: 2);

    for (final background in [AppColors.background, AppColors.backgroundDeep]) {
      expect(
        _contrast(_dotColor(tester, 2), background),
        greaterThanOrEqualTo(3),
      );
      expect(
        _contrast(_dotColor(tester, 0), background),
        greaterThanOrEqualTo(3),
      );
    }
  });

  testWidgets('the active dot is wider, so it does not rely on colour', (
    tester,
  ) async {
    await _pump(tester, currentIndex: 1);
    await tester.pumpAndSettle();

    Size pill(int index) => tester.getSize(
      find.descendant(
        of: _dots.at(index),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(pill(1).width, greaterThan(pill(0).width));
  });

  testWidgets('each dot announces its slide and the current one is selected', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, count: 3, currentIndex: 1);

    expect(
      tester.getSemantics(_dots.at(0)),
      matchesSemantics(
        label: 'Slide 1 of 3',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasSelectedState: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    expect(
      tester.getSemantics(_dots.at(1)),
      matchesSemantics(
        label: 'Slide 2 of 3',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('a tap selects the page of the dot', (tester) async {
    final selected = await _pump(tester);

    await tester.tap(_dots.at(4));

    expect(selected, [4]);
  });

  for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
    testWidgets('${key.keyLabel} on a focused dot selects its page', (
      tester,
    ) async {
      final selected = await _pump(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(key);

      expect(selected, [2]);
    });
  }

  testWidgets('with reduced motion the active dot changes without animating', (
    tester,
  ) async {
    reduceMotion(tester);
    await _pump(tester);

    await _pump(tester, currentIndex: 3);
    await tester.pump();

    expect(tester.binding.hasScheduledFrame, isFalse);
    final pill = tester.getSize(
      find.descendant(
        of: _dots.at(3),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(pill.width, AppSpacing.xxl);
  });
}
