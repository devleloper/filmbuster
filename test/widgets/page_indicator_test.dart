import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/page_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/contrast.dart';
import '../support/test_view.dart';

Future<List<int>> _pump(
  WidgetTester tester, {
  int count = 6,
  int currentIndex = 0,
}) async {
  final selected = <int>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Center(
        child: PageIndicator(
          count: count,
          currentIndex: currentIndex,
          onSelected: selected.add,
        ),
      ),
    ),
  );
  return selected;
}

final _strip = find.byType(PageIndicator);

final _dots = find.descendant(
  of: _strip,
  matching: find.byType(AnimatedContainer),
);

Color _dotColor(WidgetTester tester, int index) {
  final dot = tester.widget<AnimatedContainer>(_dots.at(index));
  return (dot.decoration! as BoxDecoration).color!;
}

void main() {
  testWidgets('the strip is a target at least 48 dp in both directions', (
    tester,
  ) async {
    await _pump(tester);

    expect(_dots, findsNWidgets(6));
    final size = tester.getSize(_strip);
    expect(size.width, greaterThanOrEqualTo(kMinInteractiveDimension));
    expect(size.height, greaterThanOrEqualTo(kMinInteractiveDimension));
  });

  testWidgets('active and inactive dots clear 3:1 against the page', (
    tester,
  ) async {
    await _pump(tester, currentIndex: 2);

    for (final dot in [2, 0]) {
      expect(
        contrastRatio(_dotColor(tester, dot), AppColors.background),
        greaterThanOrEqualTo(3),
      );
    }
  });

  testWidgets('the active dot is wider, so it does not rely on colour', (
    tester,
  ) async {
    await _pump(tester, currentIndex: 1);

    expect(
      tester.getSize(_dots.at(1)).width,
      greaterThan(tester.getSize(_dots.at(0)).width),
    );
  });

  testWidgets('a tap on a dot selects its page', (tester) async {
    final selected = await _pump(tester, currentIndex: 2);

    for (var page = 0; page < 6; page++) {
      await tester.tap(_dots.at(page));
    }

    expect(selected, [0, 1, 2, 3, 4, 5]);
  });

  testWidgets('a tap above, below or beside the dots selects the nearest '
      'page', (tester) async {
    final selected = await _pump(tester);
    final strip = tester.getRect(_strip).deflate(1);
    final third = tester.getCenter(_dots.at(2)).dx;

    await tester.tapAt(Offset(third, strip.top));
    await tester.tapAt(Offset(third, strip.bottom));
    await tester.tapAt(strip.centerLeft);
    await tester.tapAt(strip.centerRight);

    expect(selected, [2, 2, 0, 5]);
  });

  testWidgets('screen readers hear the position and step through the pages', (
    tester,
  ) async {
    final selected = await _pump(tester, currentIndex: 2);

    expect(
      tester.getSemantics(_strip),
      isSemantics(
        label: 'Featured film',
        value: '3 of 6',
        increasedValue: '4 of 6',
        decreasedValue: '2 of 6',
        isSlider: true,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );

    final position = find.semantics.byLabel('Featured film');
    tester.semantics.increase(position);
    tester.semantics.decrease(position);
    expect(selected, [3, 1]);
  });

  testWidgets('screen readers step from the last page to the first and back', (
    tester,
  ) async {
    final position = find.semantics.byLabel('Featured film');

    final fromLast = await _pump(tester, currentIndex: 5);
    tester.semantics.increase(position);
    expect(fromLast, [0]);

    final fromFirst = await _pump(tester);
    tester.semantics.decrease(position);
    expect(fromFirst, [5]);
  });

  testWidgets('with reduced motion the active dot changes without animating', (
    tester,
  ) async {
    reduceMotion(tester);
    await _pump(tester);
    final active = tester.getSize(_dots.at(0)).width;

    await _pump(tester, currentIndex: 3);
    await tester.pump();

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.getSize(_dots.at(3)).width, active);
  });
}
