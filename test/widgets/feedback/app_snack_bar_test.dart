import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/feedback/app_snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';
import '../../support/inter.dart';
import '../../support/test_view.dart';

void main() {
  setUpAll(loadInter);

  Widget screenWithButton(void Function(BuildContext context) onPressed) =>
      inApp(
        Center(
          child: Builder(
            builder: (context) => GestureDetector(
              onTap: () => onPressed(context),
              child: const Text('Fail'),
            ),
          ),
        ),
      );

  Future<void> showError(
    WidgetTester tester,
    String message, {
    double? bottomInset,
  }) async {
    await tester.pumpWidget(
      screenWithButton(
        (context) => bottomInset == null
            ? showErrorSnackBar(context, message)
            : showErrorSnackBar(context, message, bottomInset: bottomInset),
      ),
    );
    await tester.tap(find.text('Fail'));
    await tester.pumpAndSettle();
  }

  /// The box around [message], icon included.
  Rect panelOf(WidgetTester tester, String message) => tester.getRect(
    find.ancestor(of: find.text(message), matching: find.byType(Row)).first,
  );

  testWidgets('shows the message with an error icon', (tester) async {
    await showError(tester, 'Playback failed');

    expect(find.text('Playback failed'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('screen readers announce the message', (tester) async {
    await showError(tester, 'Playback failed');

    expect(
      tester.getSemantics(find.text('Playback failed')),
      isSemantics(label: 'Playback failed', isLiveRegion: true),
    );
  });

  testWidgets('a new error replaces the one on screen', (tester) async {
    var count = 0;
    await tester.pumpWidget(
      screenWithButton(
        (context) => showErrorSnackBar(context, 'Error ${++count}'),
      ),
    );

    await tester.tap(find.text('Fail'));
    await tester.pump();
    await tester.tap(find.text('Fail'));
    await tester.pumpAndSettle();

    expect(find.text('Error 1'), findsNothing);
    expect(find.text('Error 2'), findsOneWidget);
  });

  testWidgets('goes away on its own', (tester) async {
    await showError(tester, 'Playback failed');

    await tester.pump(AppDurations.errorMessage);
    await tester.pumpAndSettle();

    expect(find.text('Playback failed'), findsNothing);
  });

  testWidgets('is centred and no wider than its message needs', (tester) async {
    useViewSize(tester, const Size(1440, 900));
    await showError(tester, 'Playback failed');

    final panel = panelOf(tester, 'Playback failed');
    expect(panel.width, lessThan(300));
    expect(panel.center.dx, moreOrLessEquals(720, epsilon: 1));
  });

  testWidgets('stays above the given inset', (tester) async {
    useViewSize(tester, referencePhone);
    await showError(tester, 'Playback failed', bottomInset: 120);

    expect(
      panelOf(tester, 'Playback failed').bottom,
      lessThanOrEqualTo(referencePhone.height - 120),
    );
  });

  testWidgets('wraps a long message on a narrow phone at double text size', (
    tester,
  ) async {
    const message =
        'The film cannot be played on this device. Try another '
        'source or check the connection to your server.';
    useViewSize(tester, compactPhone);
    useTextScale(tester, 2);

    await showError(tester, message);

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.text(message)).right,
      lessThanOrEqualTo(compactPhone.width),
    );
  });

  testWidgets('keeps the message at 4.5:1', (tester) async {
    await showError(tester, 'Playback failed');

    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });
}
