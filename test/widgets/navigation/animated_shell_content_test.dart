import 'package:filmbuster/presentation/widgets/navigation/animated_shell_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';
import '../../support/opacity.dart';
import '../../support/test_view.dart';

void main() {
  late FocusNode homeField;
  late FocusNode searchField;

  setUp(() {
    homeField = FocusNode(debugLabel: 'home');
    searchField = FocusNode(debugLabel: 'search');
  });

  tearDown(() {
    homeField.dispose();
    searchField.dispose();
  });

  Widget shell(int currentIndex) => inApp(
    AnimatedShellContent(
      currentIndex: currentIndex,
      children: [
        Focus(focusNode: homeField, child: const Text('Home')),
        Focus(focusNode: searchField, child: const Text('Search')),
      ],
    ),
  );

  testWidgets('a hidden branch takes no focus', (tester) async {
    await tester.pumpWidget(shell(0));

    searchField.requestFocus();
    await tester.pump();

    expect(searchField.hasFocus, isFalse);
  });

  testWidgets('switching away from a tab takes focus out of it', (
    tester,
  ) async {
    await tester.pumpWidget(shell(0));
    homeField.requestFocus();
    await tester.pump();
    expect(homeField.hasFocus, isTrue);

    await tester.pumpWidget(shell(1));
    await tester.pumpAndSettle();

    expect(homeField.hasFocus, isFalse);
  });

  double opacityOf(WidgetTester tester, String tab) =>
      paintedOpacityOf(tester, find.text(tab));

  Future<void> expectOneTabAtATime(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      final shown = [
        for (final tab in ['Home', 'Search'])
          if (opacityOf(tester, tab) > 0) tab,
      ];
      expect(shown.length, lessThanOrEqualTo(1));
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  testWidgets('two tabs never show at the same time', (tester) async {
    await tester.pumpWidget(shell(0));

    await tester.pumpWidget(shell(1));
    await expectOneTabAtATime(tester);

    expect(opacityOf(tester, 'Search'), 1);
  });

  for (final delay in [60, 180, 240]) {
    testWidgets('going back after $delay ms does not make a tab flash', (
      tester,
    ) async {
      await tester.pumpWidget(shell(0));
      await tester.pumpWidget(shell(1));
      await tester.pump(Duration(milliseconds: delay));
      final home = opacityOf(tester, 'Home');
      final search = opacityOf(tester, 'Search');

      await tester.pumpWidget(shell(0));

      expect(opacityOf(tester, 'Home'), closeTo(home, 0.01));
      expect(opacityOf(tester, 'Search'), closeTo(search, 0.01));
      await expectOneTabAtATime(tester);
      expect(opacityOf(tester, 'Home'), 1);
    });
  }

  group('with reduced motion', () {
    testWidgets('switching tabs is instant', (tester) async {
      reduceMotion(tester);
      Widget shell(int currentIndex) => inApp(
        Center(
          child: SizedBox.expand(
            child: AnimatedShellContent(
              currentIndex: currentIndex,
              children: const [Text('Home'), Text('Search')],
            ),
          ),
        ),
      );
      await tester.pumpWidget(shell(0));

      await tester.pumpWidget(shell(1));
      await tester.pump();

      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });
}
