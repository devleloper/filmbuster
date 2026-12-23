import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/presentation/features/player/models/player_tracks.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_controls.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_overlay_data.dart';
import 'package:filmbuster/presentation/widgets/app_focusable.dart';
import 'package:filmbuster/presentation/widgets/glass_sheet.dart';
import 'package:filmbuster/presentation/widgets/selectable_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/focus.dart';
import '../../../support/inter.dart';
import '../../../support/player_overlay_harness.dart';
import '../../../support/test_view.dart';

const _source = PlayerSource(
  url: 'https://example.org/bbb-720.mp4',
  label: '720p',
);

const _portrait = Size(390, 844);
const _landscape = Size(844, 390);
const _tablet = Size(768, 1024);
const _desktop = Size(1440, 900);

const _windows = [_portrait, Size(360, 640), _landscape, _tablet, _desktop];

const _quality = 'Quality: 720p';
const _menuButtons = [_quality, 'Subtitles', 'Audio'];

final _menu = find.byType(GlassSheet);

Finder _button(String label) => find.byWidgetPredicate(
  (w) => w is AppFocusable && w.semanticLabel == label,
);

Future<void> _pump(
  WidgetTester tester,
  Size window, {
  double textScale = 1,
  int subtitleCount = 1,
}) async {
  useViewSize(tester, window);
  useTextScale(tester, textScale);
  await tester.pumpWidget(
    inApp(
      PlayerControls(
        data: PlayerOverlayData(
          status: samplePlayback,
          sources: const [_source],
          currentSource: _source,
          tracks: PlayerTracks(
            audio: const [
              MediaTrack(id: '1', title: 'English'),
              MediaTrack(id: '2', title: 'French'),
            ],
            audioId: '1',
            subtitles: [
              for (var i = 1; i <= subtitleCount; i++)
                MediaTrack(id: '$i', title: 'Subtitles $i'),
            ],
            subtitlesOff: true,
          ),
        ),
        commands: CallbackPlayerCommands(),
        onSeekDragChanged: (_) {},
        onMenuOpenChanged: (_) {},
      ),
    ),
  );
}

Future<void> _open(WidgetTester tester, String label) async {
  await tester.tap(_button(label));
  await tester.pumpAndSettle();
}

/// Focuses the button labelled [label] and presses Enter on it.
Future<void> _openWithKeys(WidgetTester tester, String label) async {
  final icon = find.descendant(of: _button(label), matching: find.byType(Icon));
  Focus.of(tester.element(icon)).requestFocus();
  await tester.pump();
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadInter);

  testWidgets('is a sheet along the bottom of an upright phone', (
    tester,
  ) async {
    await _pump(tester, _portrait);
    await _open(tester, _quality);

    final sheet = tester.getRect(find.byType(BottomSheet));
    expect(sheet.width, _portrait.width);
    expect(sheet.bottom, _portrait.height);
  });

  for (final window in const [_landscape, _tablet, _desktop]) {
    testWidgets('is a panel above the buttons at ${window.width.toInt()} dp '
        'wide', (tester) async {
      await _pump(tester, window);
      final button = tester.getRect(_button(_quality));
      await _open(tester, _quality);

      final panel = tester.getRect(_menu);
      expect(find.byType(BottomSheet), findsNothing);
      expect(panel.bottom, lessThan(button.top));
      expect(panel.width, lessThan(window.width / 2));
    });
  }

  for (final window in _windows) {
    final size = '${window.width.toInt()}x${window.height.toInt()}';

    for (final scale in [1.0, 2.0]) {
      testWidgets('$size, text scale $scale: every menu stays inside the '
          'window', (tester) async {
        await _pump(tester, window, textScale: scale);

        for (final label in _menuButtons) {
          await tester.ensureVisible(_button(label));
          await _open(tester, label);

          expect(tester.takeException(), isNull, reason: label);
          final menu = tester.getRect(_menu);
          expect(menu.left, greaterThanOrEqualTo(0), reason: label);
          expect(menu.top, greaterThanOrEqualTo(0), reason: label);
          expect(menu.right, lessThanOrEqualTo(window.width), reason: label);
          expect(menu.bottom, lessThanOrEqualTo(window.height), reason: label);
          expect(find.byType(SelectableRow).hitTestable(), findsWidgets);

          await tester.tap(find.byIcon(Icons.close));
          await tester.pumpAndSettle();
          expect(_menu, findsNothing, reason: label);
        }
      });
    }

    testWidgets('$size: a long list of tracks scrolls inside the window', (
      tester,
    ) async {
      await _pump(tester, window, subtitleCount: 40);
      await _open(tester, 'Subtitles');
      final menu = tester.getRect(_menu);
      expect(menu.top, greaterThanOrEqualTo(0));
      expect(menu.bottom, lessThanOrEqualTo(window.height));

      await tester.ensureVisible(find.text('Subtitles 40'));
      await tester.pumpAndSettle();

      expect(find.text('Subtitles 40').hitTestable(), findsOneWidget);
    });
  }

  for (final (before, after) in const [
    (Size(820, 1180), Size(1180, 820)),
    (Size(1180, 820), Size(820, 1180)),
    (_desktop, Size(700, 560)),
  ]) {
    testWidgets('a menu opened at ${before.width.toInt()}x'
        '${before.height.toInt()} stays in reach at ${after.width.toInt()}x'
        '${after.height.toInt()}', (tester) async {
      await _pump(tester, before, subtitleCount: 40);
      await _open(tester, 'Subtitles');

      useViewSize(tester, after);
      await tester.pumpAndSettle();

      final menu = tester.getRect(_menu);
      expect((Offset.zero & after).intersect(menu), menu);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(_menu, findsNothing);
    });
  }

  for (final window in const [_portrait, _landscape, _desktop]) {
    final width = '${window.width.toInt()} dp';

    for (final label in _menuButtons) {
      testWidgets('$width: choosing in the $label menu gives the focus back to '
          'its button', (tester) async {
        await _pump(tester, window);
        await _openWithKeys(tester, label);
        expect(focusIsIn(find.byType(SelectableRow).first), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(_menu, findsNothing);
        expect(focusIsIn(_button(label)), isTrue);
      });
    }

    testWidgets('$width: Escape closes a menu and gives the focus back to its '
        'button', (tester) async {
      await _pump(tester, window);
      await _openWithKeys(tester, 'Audio');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(_menu, findsNothing);
      expect(focusIsIn(_button('Audio')), isTrue);
    });

    testWidgets('$width: a tap beside a menu closes it', (tester) async {
      await _pump(tester, window);
      await _open(tester, 'Audio');

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      expect(_menu, findsNothing);
    });
  }

  testWidgets('arrows move between the options', (tester) async {
    await _pump(tester, _desktop);
    await _openWithKeys(tester, 'Audio');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();

    expect(focusIsIn(find.widgetWithText(SelectableRow, 'French')), isTrue);
  });

  testWidgets('a panel only fades, and briefly, when the platform reduces '
      'motion', (tester) async {
    reduceMotion(tester);
    await _pump(tester, _desktop);

    await tester.tap(_button('Audio'));
    await tester.pump();
    final openingAt = tester.getRect(_menu);
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.getRect(_menu), openingAt);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
