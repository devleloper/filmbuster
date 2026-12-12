import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_icon_button.dart';
import 'package:filmbuster/presentation/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/poppins.dart';
import '../support/test_view.dart';

void main() {
  setUpAll(loadPoppins);

  testWidgets('renders label above the field, hint, and helper text', (
    tester,
  ) async {
    await tester.pumpWidget(
      inApp(
        const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: AppTextField(
              label: 'Server address',
              hintText: 'https://media.home.arpa',
              helperText: 'Use https for remote servers.',
            ),
          ),
        ),
      ),
    );

    expect(find.text('Server address'), findsOneWidget);
    expect(find.text('https://media.home.arpa'), findsOneWidget);
    expect(find.text('Use https for remote servers.'), findsOneWidget);

    expect(
      tester.getTopLeft(find.text('Server address')).dy,
      lessThan(tester.getTopLeft(find.byType(TextField)).dy),
    );
    expect(
      tester.getBottomLeft(find.byType(TextField)).dy,
      lessThan(
        tester.getTopLeft(find.text('Use https for remote servers.')).dy,
      ),
    );
  });

  testWidgets('error text replaces helper text with error icon, liveRegion '
      'semantics, and error border', (tester) async {
    await tester.pumpWidget(
      inApp(
        const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: AppTextField(
              label: 'Server address',
              helperText: 'Use https.',
              errorText: "Enter your server's address.",
            ),
          ),
        ),
      ),
    );

    expect(find.text('Use https.'), findsNothing);
    expect(find.text("Enter your server's address."), findsOneWidget);

    final icon = tester.widget<Icon>(find.byIcon(Icons.error_outline_rounded));
    expect(icon.color, AppColors.error);
    expect(icon.size, AppSizes.iconSm);

    expect(
      tester.getSemantics(find.text("Enter your server's address.")),
      isSemantics(isLiveRegion: true),
    );

    final container = tester.widget<Container>(
      find.descendant(
        of: find.byType(AppTextField),
        matching: find.byWidgetPredicate(
          (w) => w is Container && w.decoration is BoxDecoration,
        ),
      ),
    );
    final border = (container.decoration! as BoxDecoration).border! as Border;
    expect(border.top.color, AppColors.error);
  });

  testWidgets('supports trailing action, URL config, multiline, readOnly, and '
      'submission', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var pasted = 0;
    String? submitted;

    await tester.pumpWidget(
      inApp(
        Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppTextField(
              controller: controller,
              label: 'Server URL',
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              maxLines: 3,
              trailing: AppIconButton(
                icon: Icons.content_paste_rounded,
                semanticLabel: 'Paste',
                onPressed: () => pasted++,
              ),
              onSubmitted: (value) => submitted = value,
            ),
          ),
        ),
      ),
    );

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.keyboardType, TextInputType.url);
    expect(textField.autocorrect, isFalse);
    expect(textField.maxLines, 3);

    await tester.tap(find.bySemanticsLabel('Paste'));
    expect(pasted, 1);

    await tester.enterText(find.byType(TextField), 'https://example.test');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(submitted, 'https://example.test');
  });

  testWidgets('readOnly prevents editing while staying readable', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'https://media.home.arpa');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      inApp(
        Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppTextField(
              controller: controller,
              label: 'Server address',
              readOnly: true,
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'https://other.test');
    expect(controller.text, 'https://media.home.arpa');
  });

  testWidgets('draws focus ring under keyboard highlight mode', (tester) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );

    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      inApp(
        Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppTextField(label: 'Server address', focusNode: focusNode),
          ),
        ),
      ),
    );

    focusNode.requestFocus();
    await tester.pump();

    CustomPaint fieldPaint() => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(AppTextField),
            matching: find.byType(CustomPaint),
          ),
        )
        .first;

    focusNode.unfocus();
    await tester.pump();
    await tester.pump();
    expect(fieldPaint().foregroundPainter, isNull);

    focusNode.requestFocus();
    await tester.pump();
    await tester.pump();

    expect(focusNode.hasFocus, isTrue);
    expect(fieldPaint().foregroundPainter, isNotNull);

    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTouch;
    await tester.pump();
    expect(fieldPaint().foregroundPainter, isNull);
  });

  testWidgets('fits a 320 dp phone at text scale 2.0 with error and trailing '
      'action', (tester) async {
    await expectFitsCompactPhoneAtDoubleText(
      tester,
      inApp(
        Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppTextField(
              label: 'Server address',
              hintText: 'https://media.home.arpa',
              errorText:
                  "This doesn't look like a web address. Example: https://media.home.arpa",
              trailing: AppIconButton(
                icon: Icons.content_paste_rounded,
                semanticLabel: 'Paste',
                onPressed: () {},
              ),
            ),
          ),
        ),
      ),
    );
  });
}
