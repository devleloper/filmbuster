import 'package:filmbuster/presentation/features/player/widgets/overlay/player_transport.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/app.dart';
import '../../../../support/contrast.dart';
import '../../../../support/focus.dart';
import '../../../../support/tap_area.dart';

Future<void> _pump(
  WidgetTester tester, {
  bool isPlaying = true,
  bool isOverVideo = false,
  VoidCallback? onPlayPause,
  ValueChanged<int>? onSeekBy,
  FocusNode? playPauseFocusNode,
}) => tester.pumpWidget(
  inApp(
    Center(
      child: PlayerTransport(
        isPlaying: isPlaying,
        isOverVideo: isOverVideo,
        onPlayPause: onPlayPause ?? () {},
        onSeekBy: onSeekBy ?? (_) {},
        playPauseFocusNode: playPauseFocusNode,
      ),
    ),
  ),
);

/// The colour behind [icon] when the scene under the controls is white.
Color _behind(WidgetTester tester, IconData icon) {
  final fills = tester
      .widgetList<DecoratedBox>(
        find.ancestor(
          of: find.byIcon(icon),
          matching: find.descendant(
            of: find.byType(PlayerTransport),
            matching: find.byType(DecoratedBox),
          ),
        ),
      )
      .map((box) => (box.decoration as BoxDecoration).color!);
  return fills.toList().reversed.fold(
    Colors.white,
    (background, fill) => Color.alphaBlend(fill, background),
  );
}

void main() {
  testWidgets('one button pauses a playing film and plays a paused one', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.semantics.byLabel('Pause'), findsOne);
    expect(find.semantics.byLabel('Play'), findsNothing);
    expect(find.byIcon(Icons.pause), findsOneWidget);

    await _pump(tester, isPlaying: false);
    expect(find.semantics.byLabel('Play'), findsOne);
    expect(find.semantics.byLabel('Pause'), findsNothing);
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
  });

  testWidgets('the skip buttons move 10 seconds each way', (tester) async {
    final skips = <int>[];
    await _pump(tester, onSeekBy: skips.add);

    await tester.tap(find.byIcon(Icons.replay_10));
    await tester.tap(find.byIcon(Icons.forward_10));

    expect(skips, [-10, 10]);
  });

  for (final isOverVideo in [false, true]) {
    final place = isOverVideo ? 'over the video' : 'beside the video';

    testWidgets('each button is tappable across its whole area $place', (
      tester,
    ) async {
      var toggles = 0;
      final skips = <int>[];
      await _pump(
        tester,
        isOverVideo: isOverVideo,
        onPlayPause: () => toggles++,
        onSeekBy: skips.add,
      );

      await expectWholeNodeTappable(tester, 'Pause', () => toggles);
      await expectWholeNodeTappable(
        tester,
        'Back 10 seconds',
        () => skips.where((seconds) => seconds < 0).length,
      );
      await expectWholeNodeTappable(
        tester,
        'Forward 10 seconds',
        () => skips.where((seconds) => seconds > 0).length,
      );
    });
  }

  testWidgets('over the video the icons stand out from a white scene', (
    tester,
  ) async {
    await _pump(tester, isOverVideo: true);

    for (final (icon, color) in const [
      (Icons.replay_10, AppColors.textPrimary),
      (Icons.pause, AppColors.onAccent),
      (Icons.forward_10, AppColors.textPrimary),
    ]) {
      expect(
        contrastRatio(color, _behind(tester, icon)),
        greaterThanOrEqualTo(3),
        reason: '$icon',
      );
    }
  });

  testWidgets('the play button takes the focus it is given, and Select '
      'presses it', (tester) async {
    var toggles = 0;
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await _pump(
      tester,
      onPlayPause: () => toggles++,
      playPauseFocusNode: focusNode,
    );

    focusNode.requestFocus();
    await tester.pump();
    expect(focusIsIn(find.byType(PlayerTransport)), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);

    expect(toggles, 1);
  });
}
