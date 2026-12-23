import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/opacity.dart';

void main() {
  testWidgets('two see-through pages never show at the same time', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        theme: buildAppTheme(onGlass: true),
        home: const Text('Home'),
      ),
    );

    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Text('Film')),
    );
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      final home = find.text('Home');
      final shown = [
        if (home.evaluate().isNotEmpty) paintedOpacityOf(tester, home),
        paintedOpacityOf(tester, find.text('Film', skipOffstage: false)),
      ].where((opacity) => opacity > 0);
      expect(shown.length, lessThanOrEqualTo(1));
    }
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsNothing);
    expect(find.text('Film'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
