import 'package:filmbuster/presentation/features/search/widgets/search_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/focus.dart';
import '../../../support/inter.dart';
import '../../../support/test_view.dart';

const _desktop = Size(1280, 800);

void main() {
  late TextEditingController query;
  late FocusNode focusNode;
  late List<String> submitted;

  setUpAll(loadInter);
  setUp(() {
    query = TextEditingController();
    focusNode = FocusNode();
    submitted = [];
  });
  tearDown(() {
    query.dispose();
    focusNode.dispose();
  });

  Future<void> pumpField(
    WidgetTester tester, {
    Size size = referencePhone,
    NavigationMode navigationMode = NavigationMode.traditional,
  }) {
    useViewSize(tester, size);
    return tester.pumpWidget(
      inApp(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(navigationMode: navigationMode),
            child: Center(
              child: SearchField(
                controller: query,
                focusNode: focusNode,
                onSubmit: submitted.add,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('the Search key of the keyboard submits the query', (
    tester,
  ) async {
    await pumpField(tester);

    await tester.enterText(find.byType(TextField), 'dune');
    await tester.testTextInput.receiveAction(TextInputAction.search);

    expect(submitted, ['dune']);
  });

  testWidgets('a wide window adds a button named by its visible text', (
    tester,
  ) async {
    await pumpField(tester, size: _desktop);

    await tester.enterText(find.byType(TextField), 'dune');
    await tester.tap(find.bySemanticsLabel('Find'));

    expect(submitted, ['dune']);
  });

  testWidgets('a phone leaves submitting to its keyboard', (tester) async {
    await pumpField(tester);

    expect(find.text('Find'), findsNothing);
  });

  testWidgets('the field is named for screen readers', (tester) async {
    await pumpField(tester);

    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Search'))),
      isSemantics(isTextField: true, isFocusable: true),
    );
  });

  testWidgets('Clear appears with the first letter', (tester) async {
    await pumpField(tester);
    expect(find.bySemanticsLabel('Clear'), findsNothing);

    await tester.enterText(find.byType(TextField), 'd');
    await tester.pump();

    expect(find.bySemanticsLabel('Clear'), findsOneWidget);
  });

  testWidgets('Clear empties the field, resets the search and keeps the '
      'cursor', (tester) async {
    await pumpField(tester);
    await tester.enterText(find.byType(TextField), 'dune');
    await tester.pump();
    focusNode.unfocus();
    await tester.pump();

    await tester.tap(find.bySemanticsLabel('Clear'));
    await tester.pump();

    expect(query.text, isEmpty);
    expect(submitted, ['']);
    expect(focusNode.hasPrimaryFocus, isTrue);
    expect(find.bySemanticsLabel('Clear'), findsNothing);
  });

  testWidgets('Clear is large enough to tap', (tester) async {
    query.text = 'dune';
    await pumpField(tester);

    final clear = tester.getSize(find.bySemanticsLabel('Clear'));

    expect(clear.width, greaterThanOrEqualTo(kMinInteractiveDimension));
    expect(clear.height, greaterThanOrEqualTo(kMinInteractiveDimension));
  });

  testWidgets('Tab goes from the field to Clear, then to Find', (tester) async {
    useKeyboardHighlight();
    await pumpField(tester, size: _desktop);
    await tester.enterText(find.byType(TextField), 'dune');
    await tester.pump();

    await pressTab(tester);
    expect(focusIsIn(find.bySemanticsLabel('Clear')), isTrue);
    await pressTab(tester);
    expect(focusIsIn(find.bySemanticsLabel('Find')), isTrue);
  });

  testWidgets('right on a remote moves through the query, then on to Clear '
      'and Find', (tester) async {
    await pumpField(
      tester,
      size: _desktop,
      navigationMode: NavigationMode.directional,
    );
    await tester.enterText(find.byType(TextField), 'dune');
    query.selection = const TextSelection.collapsed(offset: 3);
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(focusNode.hasPrimaryFocus, isTrue);
    expect(query.selection.extentOffset, 4);

    for (final label in ['Clear', 'Find']) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(focusIsIn(find.bySemanticsLabel(label)), isTrue, reason: label);
    }
  });

  testWidgets('right on a keyboard stays in the query', (tester) async {
    await pumpField(tester, size: _desktop);
    await tester.enterText(find.byType(TextField), 'dune');
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();

    expect(focusNode.hasPrimaryFocus, isTrue);
  });

  testWidgets('fits the narrowest phone at double text size', (tester) async {
    query.text = 'cosmos laundromat';
    useTextScale(tester, 2);
    await pumpField(tester, size: compactPhone);

    expect(tester.takeException(), isNull);
  });
}
