import 'package:filmbuster/core/utils/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ResponsiveLayout> _layoutIn(
  WidgetTester tester,
  Size window, {
  EdgeInsets safeArea = EdgeInsets.zero,
}) async {
  late ResponsiveLayout layout;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: window, padding: safeArea),
      child: Builder(
        builder: (context) {
          layout = ResponsiveLayout.of(context);
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return layout;
}

void main() {
  group('ResponsiveLayout breakpoints', () {
    const breakpoints = [
      (360.0, ResponsiveBreakpoint.compact),
      (649.0, ResponsiveBreakpoint.compact),
      (650.0, ResponsiveBreakpoint.medium),
      (999.0, ResponsiveBreakpoint.medium),
      (1000.0, ResponsiveBreakpoint.expanded),
      (1920.0, ResponsiveBreakpoint.expanded),
    ];
    for (final (width, breakpoint) in breakpoints) {
      testWidgets('a ${width.toInt()} dp window is $breakpoint', (
        tester,
      ) async {
        final layout = await _layoutIn(tester, Size(width, 800));

        expect(layout.breakpoint, breakpoint);
      });
    }
  });

  testWidgets('the content clears a notch on either side', (tester) async {
    const window = Size(844, 390);
    final plain = await _layoutIn(tester, window);
    expect(plain.pageMargins, const EdgeInsets.symmetric(horizontal: 40));

    final notched = await _layoutIn(
      tester,
      window,
      safeArea: const EdgeInsets.only(left: 59, right: 21),
    );
    expect(notched.leadingMargin, 67);
    expect(notched.trailingMargin, 40);
  });

  testWidgets('the header clears a tall status bar', (tester) async {
    const window = Size(402, 874);
    final plain = await _layoutIn(tester, window);
    final notched = await _layoutIn(
      tester,
      window,
      safeArea: const EdgeInsets.only(top: 62),
    );

    expect(plain.headerTop, 40);
    for (final top in [
      notched.headerTop,
      notched.backButtonTop,
      notched.glassButtonTop,
    ]) {
      expect(top, 62);
    }
  });

  testWidgets('six posters fill the row of a desktop window', (tester) async {
    for (final width in [1000.0, 1440.0, 1920.0]) {
      final layout = await _layoutIn(tester, Size(width, 900));

      final row = 6 * layout.posterCardWidth + 5 * layout.posterGap;

      expect(
        layout.leadingMargin + row,
        inInclusiveRange(width - 63, width - layout.trailingMargin),
      );
    }
  });
}
