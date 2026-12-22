import 'package:filmbuster/domain/models/content_license.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/attribution/license_credit.dart';
import 'package:filmbuster/presentation/widgets/text_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';
import '../../support/focus.dart';
import '../../support/inter.dart';
import '../../support/recording_url_launcher.dart';
import '../../support/tap_area.dart';
import '../../support/test_view.dart';

const _attribution =
    '(c) copyright 2008, Blender Foundation / www.bigbuckbunny.org';

final _licenseUrl = Uri.parse('https://creativecommons.org/licenses/by/3.0/');
final _sourceUrl = Uri.parse('https://peach.blender.org/about/');

LicenseCredit _credit({
  Uri? licenseUrl,
  Uri? sourceUrl,
  bool isModified = false,
}) => LicenseCredit(
  license: ContentLicense(
    spdxId: 'CC-BY-3.0',
    name: 'CC BY 3.0',
    url: licenseUrl,
  ),
  attribution: _attribution,
  sourceUrl: sourceUrl,
  isModified: isModified,
);

LicenseCredit _fullCredit() =>
    _credit(licenseUrl: _licenseUrl, sourceUrl: _sourceUrl, isModified: true);

void main() {
  setUpAll(loadInter);

  testWidgets('shows the attribution word for word', (tester) async {
    await tester.pumpWidget(inApp(Center(child: _fullCredit())));

    expect(find.text(_attribution), findsOneWidget);
  });

  testWidgets('says that the pictures were changed only when they were', (
    tester,
  ) async {
    const notice = 'Poster and still cropped and resized.';

    await tester.pumpWidget(inApp(Center(child: _credit())));
    expect(find.text(notice), findsNothing);

    await tester.pumpWidget(inApp(Center(child: _credit(isModified: true))));
    expect(find.text(notice), findsOneWidget);
  });

  testWidgets('opens the licence and the source in the browser', (
    tester,
  ) async {
    final launcher = useRecordingUrlLauncher();
    await tester.pumpWidget(inApp(Center(child: _fullCredit())));

    await tester.tap(find.text('CC BY 3.0'));
    await tester.tap(find.text('peach.blender.org'));

    expect(launcher.launched, [_licenseUrl, _sourceUrl]);
  });

  testWidgets('Tab reaches the licence, then the source', (tester) async {
    final launcher = useRecordingUrlLauncher();
    await tester.pumpWidget(inApp(Center(child: _fullCredit())));

    await pressTab(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await pressTab(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);

    expect(launcher.launched, [_licenseUrl, _sourceUrl]);
  });

  testWidgets('the links say what they lead to', (tester) async {
    await tester.pumpWidget(inApp(Center(child: _fullCredit())));

    for (final label in ['License: CC BY 3.0', 'Source: peach.blender.org']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(
          label: label,
          hint: 'Opens in browser',
          isLink: true,
          hasTapAction: true,
        ),
      );
    }
  });

  testWidgets('a licence without a page is shown as disabled text', (
    tester,
  ) async {
    await tester.pumpWidget(
      inApp(Center(child: _credit(sourceUrl: _sourceUrl))),
    );

    expect(
      tester.getSemantics(find.bySemanticsLabel('License: CC BY 3.0')),
      isSemantics(hasEnabledState: true, isEnabled: false, hasTapAction: false),
    );
  });

  testWidgets('leaves out the source when there is none', (tester) async {
    await tester.pumpWidget(
      inApp(Center(child: _credit(licenseUrl: _licenseUrl))),
    );

    expect(find.byType(TextLink), findsOneWidget);
  });

  for (final textScale in [1.0, 2.0]) {
    testWidgets('the links take taps across their whole nodes at text '
        'x$textScale', (tester) async {
      final launcher = useRecordingUrlLauncher();
      await pumpInPhoneList(tester, _fullCredit(), textScale: textScale);

      await expectWholeNodeTappable(
        tester,
        'License: CC BY 3.0',
        () => launcher.launched.where((url) => url == _licenseUrl).length,
      );
      await expectWholeNodeTappable(
        tester,
        'Source: peach.blender.org',
        () => launcher.launched.where((url) => url == _sourceUrl).length,
      );
    });

    for (final width in [320.0, 402.0]) {
      testWidgets('shows everything in full at ${width.toInt()} dp, text '
          'x$textScale', (tester) async {
        useViewSize(tester, Size(width, 800));
        useTextScale(tester, textScale);
        await tester.pumpWidget(
          inApp(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Align(alignment: Alignment.topLeft, child: _fullCredit()),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        for (final text in tester.widgetList<Text>(find.byType(Text))) {
          expect(text.maxLines, isNull, reason: text.data);
          expect(
            tester.getRect(find.byWidget(text)).right,
            lessThanOrEqualTo(width - AppSpacing.lg),
            reason: text.data,
          );
        }
      });
    }
  }
}
