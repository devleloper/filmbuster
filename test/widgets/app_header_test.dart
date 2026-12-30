import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_header.dart';
import 'package:filmbuster/presentation/widgets/app_icon_button.dart';
import 'package:filmbuster/presentation/widgets/glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/focus.dart';
import '../support/inter.dart';
import '../support/test_view.dart';
import '../support/text_layout.dart';

void main() {
  setUpAll(loadInter);

  Future<void> pumpHeader(
    WidgetTester tester, {
    Size window = referencePhone,
    String? title = 'Ada Lovelace',
    VoidCallback? onBack,
  }) {
    useViewSize(tester, window);
    return tester.pumpWidget(
      inApp(AppHeader(onBack: onBack ?? () {}, title: title)),
    );
  }

  for (final (window, disc, titleStart) in [
    (const Size(390, 844), const Rect.fromLTWH(12, 42, 48, 48), 70.0),
    (const Size(1440, 900), const Rect.fromLTWH(116, 30, 48, 48), 174.0),
  ]) {
    testWidgets('sets the title beside a frosted back button at '
        '${window.width.toInt()} dp', (tester) async {
      await pumpHeader(tester, window: window);

      final button = find.byType(AppIconButton);
      expect(tester.getRect(button), disc);
      expect(
        find.descendant(of: button, matching: find.byType(GlassSurface)),
        findsOneWidget,
      );

      final title = tester.getRect(find.text('Ada Lovelace'));
      expect(title.left, titleStart);
      expect(title.center.dy, disc.center.dy);
    });
  }

  testWidgets('uses a larger title on wide windows', (tester) async {
    double? titleSize() =>
        tester.widget<Text>(find.text('Ada Lovelace')).style?.fontSize;

    await pumpHeader(tester);
    expect(titleSize(), AppTextStyles.subsection.fontSize);

    await pumpHeader(tester, window: const Size(1280, 800));
    expect(titleSize(), AppTextStyles.section.fontSize);
  });

  testWidgets('announces the title as a heading and names the back button', (
    tester,
  ) async {
    await pumpHeader(tester);

    expect(
      tester.getSemantics(find.text('Ada Lovelace')),
      isSemantics(label: 'Ada Lovelace', isHeader: true),
    );
    expect(
      tester.getSemantics(find.byType(AppIconButton)),
      isSemantics(label: 'Back', isButton: true, hasTapAction: true),
    );
  });

  testWidgets('goes back on a tap and on Enter', (tester) async {
    var backs = 0;
    await pumpHeader(tester, onBack: () => backs++);

    await tester.tap(find.byType(AppIconButton));
    expect(backs, 1);

    await pressTab(tester);
    expect(focusIsIn(find.byType(AppIconButton)), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(backs, 2);
  });

  testWidgets('keeps a long title on one line beside the button', (
    tester,
  ) async {
    const title = 'A remarkably long screen title that does not fit a phone';
    useTextScale(tester, 2);
    await pumpHeader(tester, window: compactPhone, title: title);

    expect(tester.takeException(), isNull);
    expectOneLine(
      tester.renderObject<RenderParagraph>(find.text(title)),
      textScale: 2,
    );
  });

  testWidgets('stays below the status bar', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 59);
    addTearDown(tester.view.resetPadding);
    await pumpHeader(tester);

    expect(
      tester.getTopLeft(find.byType(AppIconButton)).dy,
      greaterThanOrEqualTo(59),
    );
  });
}
