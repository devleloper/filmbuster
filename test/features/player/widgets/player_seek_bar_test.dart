import 'package:filmbuster/presentation/features/player/models/playback_status.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_seek_bar.dart';
import 'package:filmbuster/presentation/widgets/app_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/inter.dart';
import '../../../support/player_overlay_harness.dart';
import '../../../support/test_view.dart';
import '../../../support/text_layout.dart';

/// The bubble with the time a drag would seek to is the bar's only text.
final _bubble = find.descendant(
  of: find.byType(PlayerSeekBar),
  matching: find.byType(Text),
);

final _bubbleBox = find.ancestor(of: _bubble, matching: find.byType(Container));

Future<void> _pump(
  WidgetTester tester, {
  PlaybackStatus status = samplePlayback,
  Duration? pendingTarget,
  ValueChanged<Duration>? onSeek,
  ValueChanged<bool>? onSeekDragChanged,
}) => tester.pumpWidget(
  inApp(
    Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: PlayerSeekBar(
          status: status,
          pendingTarget: pendingTarget,
          onSeek: onSeek ?? (_) {},
          onSeekDragChanged: onSeekDragChanged,
        ),
      ),
    ),
  ),
);

double _shownFraction(WidgetTester tester) =>
    tester.widget<AppSlider>(find.byType(AppSlider)).value;

void main() {
  setUpAll(loadInter);

  testWidgets('a drag shows the time under the thumb and seeks on release', (
    tester,
  ) async {
    final seeks = <Duration>[];
    final drags = <bool>[];
    await _pump(tester, onSeek: seeks.add, onSeekDragChanged: drags.add);
    final slider = tester.getRect(find.byType(AppSlider));

    final gesture = await tester.startGesture(slider.centerLeft);
    await gesture.moveTo(slider.center);
    await tester.pump();

    expect(tester.widget<Text>(_bubble).data, '04:58');
    expect(seeks, isEmpty);
    expect(drags, [true]);

    await gesture.up();
    await tester.pump();

    expect(_bubble, findsNothing);
    expect(seeks, [const Duration(minutes: 4, seconds: 58)]);
    expect(drags, [true, false]);
  });

  testWidgets('a bar that goes away mid-drag ends the drag without a seek', (
    tester,
  ) async {
    final seeks = <Duration>[];
    final drags = <bool>[];
    await _pump(tester, onSeek: seeks.add, onSeekDragChanged: drags.add);
    final slider = tester.getRect(find.byType(AppSlider));
    final gesture = await tester.startGesture(slider.centerLeft);
    await gesture.moveTo(slider.center);
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());
    await gesture.up();

    expect(drags, [true, false]);
    expect(seeks, isEmpty);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('the bubble clears the thumb at text scale $scale', (
      tester,
    ) async {
      useTextScale(tester, scale);
      await _pump(tester);
      final slider = tester.getRect(find.byType(AppSlider));

      final gesture = await tester.startGesture(slider.center);
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();

      final thumbRadius = tester
          .widget<AppSlider>(find.byType(AppSlider))
          .thumbRadius;
      expect(
        slider.center.dy - tester.getRect(_bubbleBox).bottom,
        greaterThan(thumbRadius),
      );
      await gesture.up();
    });
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('a time past the hour stays on one line at text scale $scale', (
      tester,
    ) async {
      useTextScale(tester, scale);
      await _pump(
        tester,
        status: const PlaybackStatus(duration: Duration(hours: 3)),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(AppSlider)),
      );
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();

      expectOneLine(tester.renderObject(_bubble), textScale: scale);
      await gesture.up();
    });
  }

  testWidgets('the bubble stays within the bar at both ends', (tester) async {
    await _pump(tester);
    final slider = tester.getRect(find.byType(AppSlider));

    final gesture = await tester.startGesture(slider.center);
    await gesture.moveTo(slider.centerLeft);
    await tester.pump();
    expect(tester.widget<Text>(_bubble).data, '00:00');
    expect(tester.getRect(_bubbleBox).left, slider.left);

    await gesture.moveTo(slider.centerRight);
    await tester.pump();
    expect(tester.widget<Text>(_bubble).data, '09:56');
    expect(tester.getRect(_bubbleBox).right, slider.right);
    await gesture.up();
  });

  testWidgets('holding an arrow on the focused bar shows the bubble', (
    tester,
  ) async {
    await _pump(tester);
    await focusSeekBar(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(_bubble, findsOneWidget);

    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(_bubble, findsNothing);
  });

  testWidgets('the thumb waits at a requested position until playback gets '
      'there', (tester) async {
    await _pump(tester, pendingTarget: const Duration(minutes: 4, seconds: 58));
    expect(_shownFraction(tester), 0.5);

    await _pump(tester);
    expect(_shownFraction(tester), closeTo(36 / 596, 0.0001));
  });

  testWidgets('a film of unknown length keeps the thumb at the start', (
    tester,
  ) async {
    await _pump(
      tester,
      status: const PlaybackStatus(position: Duration(seconds: 5)),
    );

    expect(_shownFraction(tester), 0);
  });
}
