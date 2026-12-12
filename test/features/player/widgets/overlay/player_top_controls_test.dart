import 'package:filmbuster/presentation/features/player/widgets/overlay/player_top_controls.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/app.dart';
import '../../../../support/player_overlay_harness.dart';
import '../../../../support/test_view.dart';

Future<void> _pump(WidgetTester tester) async {
  usePhoneView(tester, landscape: true);
  await tester.pumpWidget(
    inApp(
      PlayerTopControls(
        title: 'Big Buck Bunny',
        fillsScreen: false,
        commands: CallbackPlayerCommands(),
      ),
    ),
  );
}

void main() {
  group('VR Cinema button', () {
    final vrButton = playerButton('VR');

    testWidgets(
      'is offered on phones and tablets',
      (tester) async {
        await _pump(tester);

        expect(vrButton, findsOneWidget);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );

    testWidgets(
      'is not offered on desktops',
      (tester) async {
        await _pump(tester);

        expect(vrButton, findsNothing);
        expect(playerButton('Fullscreen'), findsOneWidget);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      }),
    );
  });
}
