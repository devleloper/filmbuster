import 'package:filmbuster/presentation/features/player/widgets/playback_error_view.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/contrast.dart';
import '../../../support/focus.dart';
import '../../../support/inter.dart';
import '../../../support/test_view.dart';

const _reason = 'This source never started playing. Try another one.';

Widget _errorView({VoidCallback? onRetry}) =>
    inApp(PlaybackErrorView(reason: _reason, onRetry: onRetry ?? () {}));

void main() {
  setUpAll(loadInter);

  testWidgets('says that the film did not load, and why', (tester) async {
    await tester.pumpWidget(_errorView());

    expect(find.text('Couldn’t load the film'), findsOneWidget);
    expect(find.text(_reason), findsOneWidget);
  });

  testWidgets('a screen reader announces the failure as it appears', (
    tester,
  ) async {
    await tester.pumpWidget(_errorView());

    expect(
      tester.getSemantics(find.text(_reason)),
      isSemantics(
        label: 'Couldn’t load the film\n$_reason',
        isLiveRegion: true,
      ),
    );
  });

  testWidgets('the whole Retry button retries', (tester) async {
    var retries = 0;
    await tester.pumpWidget(_errorView(onRetry: () => retries++));

    await tester.tap(find.text('Retry'));
    expect(retries, 1);

    final button = tester.getRect(find.byType(PrimaryButton));
    expect(button.height, greaterThanOrEqualTo(48));
    await tester.tapAt(button.deflate(1).bottomRight);
    expect(retries, 2);
  });

  testWidgets('Retry has the focus, so Enter retries at once', (tester) async {
    var retries = 0;
    await tester.pumpWidget(_errorView(onRetry: () => retries++));
    await tester.pump();
    expect(focusIsIn(find.byType(PrimaryButton)), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);

    expect(retries, 1);
  });

  test('the reason is readable on its card', () {
    expect(
      contrastRatio(AppTextStyles.note.color!, AppColors.surfaceRaised),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('fits a small phone at double text size', (tester) async {
    await expectFitsCompactPhoneAtDoubleText(tester, _errorView());
  });

  testWidgets('scrolls to Retry in a low window at double text size', (
    tester,
  ) async {
    var retries = 0;
    useViewSize(tester, const Size(640, 320));
    useTextScale(tester, 2);
    await tester.pumpWidget(_errorView(onRetry: () => retries++));
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Retry'));
    await tester.pump();
    await tester.tap(find.text('Retry'));

    expect(retries, 1);
  });
}
