import 'package:filmbuster/presentation/features/player/widgets/buffering_indicator.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/feedback/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/contrast.dart';
import '../../../support/inter.dart';
import '../../../support/opacity.dart';
import '../../../support/test_view.dart';

const _label = 'Waiting for the network…';

Future<void> _pump(WidgetTester tester) => tester.pumpWidget(
  inApp(const Center(child: BufferingIndicator(label: _label))),
);

void main() {
  setUpAll(loadInter);

  testWidgets('stays out of sight during a short wait, then fades in', (
    tester,
  ) async {
    await _pump(tester);

    await tester.pump(const Duration(milliseconds: 250));
    expect(paintedOpacityOf(tester, find.text(_label)), 0);

    await tester.pump(const Duration(milliseconds: 250));
    expect(paintedOpacityOf(tester, find.text(_label)), 1);
  });

  testWidgets('a screen reader hears only what the viewer waits for, as it '
      'appears', (tester) async {
    await _pump(tester);
    await tester.pump(AppDurations.slow);

    expect(
      tester.getSemantics(find.text(_label)),
      isSemantics(label: _label, isLiveRegion: true),
    );
    expect(find.semantics.byLabel('Loading'), findsNothing);
  });

  testWidgets('lets taps through to the player', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      inApp(
        Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
            ),
            const Center(child: BufferingIndicator(label: _label)),
          ],
        ),
      ),
    );
    await tester.pump(AppDurations.slow);

    await tester.tapAt(tester.getCenter(find.byType(AppLoadingIndicator)));

    expect(taps, 1);
  });

  testWidgets('keeps the spinner still when the platform reduces motion', (
    tester,
  ) async {
    reduceMotion(tester);
    await _pump(tester);
    await tester.pump(AppDurations.slow);

    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('stays readable over a white scene', (tester) async {
    await _pump(tester);
    await tester.pump(AppDurations.slow);

    final pill = tester.widget<DecoratedBox>(
      find
          .ancestor(of: find.text(_label), matching: find.byType(DecoratedBox))
          .first,
    );
    final behindText = Color.alphaBlend(
      (pill.decoration as BoxDecoration).color!,
      Colors.white,
    );
    expect(
      contrastRatio(AppTextStyles.label.color!, behindText),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('fits a small phone at double text size', (tester) async {
    await expectFitsCompactPhoneAtDoubleText(
      tester,
      inApp(const Center(child: BufferingIndicator(label: _label))),
    );
  });
}
