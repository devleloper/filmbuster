import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:filmbuster/presentation/widgets/cinema/self_host_explainer_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';
import '../../support/focus.dart';
import '../../support/inter.dart';
import '../../support/recording_url_launcher.dart';
import '../../support/test_view.dart';

const _title = 'Cinema runs on your own server';

void main() {
  setUpAll(loadInter);

  Future<void> openExplainer(WidgetTester tester) async {
    await tester.pumpWidget(
      inApp(
        Builder(
          builder: (context) => Center(
            child: PrimaryButton(
              onPressed: () => showSelfHostExplainerModal(context),
              child: const Text('Explain'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Explain'));
    await tester.pumpAndSettle();
  }

  testWidgets('explains how to get Cinema and closes on Got it', (
    tester,
  ) async {
    await openExplainer(tester);

    expect(find.text(_title), findsOneWidget);
    expect(find.textContaining('1. '), findsOneWidget);
    expect(find.textContaining('2. '), findsOneWidget);
    expect(find.textContaining('3. '), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text(_title), findsNothing);
  });

  testWidgets('Got it closes only the explainer when a tab has its own '
      'navigator', (tester) async {
    await tester.pumpWidget(
      inApp(
        Navigator(
          onGenerateRoute: (_) => MaterialPageRoute(
            builder: (context) => TextButton(
              onPressed: () => showSelfHostExplainerModal(context),
              child: const Text('Explain'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Explain'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    expect(find.text(_title), findsNothing);
    expect(find.text('Explain'), findsOneWidget);
  });

  testWidgets('starts on Got it, so Enter closes it', (tester) async {
    await openExplainer(tester);
    expect(focusIsIn(find.widgetWithText(PrimaryButton, 'Got it')), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.text(_title), findsNothing);
  });

  testWidgets('links to the guide and to the apps', (tester) async {
    final launcher = useRecordingUrlLauncher();
    await openExplainer(tester);

    await tester.tap(find.text('Read the self-hosting guide'));
    await tester.tap(find.text('Build the Android and macOS apps'));

    expect(launcher.launched.map((url) => url.fragment), [
      'cinema-mode',
      'platforms',
    ]);
  });

  testWidgets('fits a narrow phone at double text size', (tester) async {
    useViewSize(tester, compactPhone);
    useTextScale(tester, 2);

    await openExplainer(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Got it').hitTestable(), findsOneWidget);
  });
}
