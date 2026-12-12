import 'package:filmbuster/core/logging/log_buffer.dart';
import 'package:filmbuster/presentation/features/about/widgets/app_log_export.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/clipboard.dart';

void main() {
  testWidgets('copies the recent log to the clipboard and confirms it', (
    tester,
  ) async {
    final copied = recordClipboard(tester);
    final log = LogBuffer(capacity: 10)
      ..add('[Http] ERROR timeout')
      ..add('[Player] WARN stalled');

    await tester.pumpWidget(inApp(AppLogExport(log: log)));
    await tester.tap(find.text('Copy app log'));
    await tester.pump();

    expect(copied, ['[Http] ERROR timeout\n[Player] WARN stalled']);
    expect(find.text('App log copied'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('with an empty log leaves the clipboard alone and says so', (
    tester,
  ) async {
    final copied = recordClipboard(tester);

    await tester.pumpWidget(inApp(AppLogExport(log: LogBuffer(capacity: 10))));
    await tester.tap(find.text('Copy app log'));
    await tester.pump();

    expect(copied, isEmpty);
    expect(find.text('The app log is empty'), findsOneWidget);
    expect(find.text('App log copied'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('says so when the clipboard refuses the log', (tester) async {
    failClipboard(tester);

    await tester.pumpWidget(
      inApp(AppLogExport(log: LogBuffer(capacity: 10)..add('line'))),
    );
    await tester.tap(find.text('Copy app log'));
    await tester.pump();

    expect(find.text("Couldn't copy the app log"), findsOneWidget);
    expect(find.text('App log copied'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('is announced as a button, not a link', (tester) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(inApp(AppLogExport(log: LogBuffer(capacity: 10))));

    expect(
      tester.getSemantics(find.bySemanticsLabel('Copy app log')),
      isSemantics(label: 'Copy app log', isButton: true, isLink: false),
    );
    semantics.dispose();
  });

  testWidgets('takes keyboard focus and copies on Enter', (tester) async {
    final copied = recordClipboard(tester);

    await tester.pumpWidget(
      inApp(AppLogExport(log: LogBuffer(capacity: 10)..add('line'))),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(copied, ['line']);
    await unmountApp(tester);
  });
}
