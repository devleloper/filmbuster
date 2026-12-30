import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/presentation/features/player/models/player_tracks.dart';
import 'package:filmbuster/presentation/features/player/models/seek_steps.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_button.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_controls.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_overlay_data.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/repeat_seek_controller.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_commands.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_overlay.dart';
import 'package:filmbuster/presentation/features/player/widgets/seek_indicator.dart';
import 'package:filmbuster/presentation/features/player/widgets/video_gesture_control_layer.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_focusable.dart';
import 'package:filmbuster/presentation/widgets/app_slider.dart';
import 'package:filmbuster/presentation/widgets/glass_sheet.dart';
import 'package:flutter/gestures.dart';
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

/// A film and a platform that offer every control there is.
const _everything = PlayerOverlayData(
  status: samplePlayback,
  movieTitle: 'Big Buck Bunny',
  sources: [_source],
  currentSource: _source,
  tracks: PlayerTracks(
    audio: [
      MediaTrack(id: '1', title: 'English'),
      MediaTrack(id: '2', title: 'French'),
    ],
    subtitles: [MediaTrack(id: '3', title: 'English')],
  ),
  supportsPip: true,
  supportsVr: true,
);

const _phone = Size(390, 844);
const _phoneOnItsSide = Size(844, 390);
const _tablet = Size(768, 1024);
const _desktop = Size(1440, 900);

SemanticsFinder get _showControlsButton =>
    find.semantics.byLabel('Show player controls');

/// The button labelled [label], whichever widget draws it.
Finder _control(String label) => find.byWidgetPredicate(
  (widget) => widget is AppFocusable && widget.semanticLabel == label,
);

/// Focuses the button labelled [label], as Tab or the D-pad would.
Future<void> _focusControl(WidgetTester tester, String label) async {
  final icon = find.descendant(
    of: _control(label),
    matching: find.byType(Icon),
  );
  Focus.of(tester.element(icon)).requestFocus();
  await tester.pump();
}

Future<void> _pumpPlayer(
  WidgetTester tester, {
  PlayerCommands? commands,
  PlayerOverlayData data = _everything,
  bool landscape = true,
  bool screenReader = false,
}) async {
  usePhoneView(tester, landscape: landscape);
  if (screenReader) {
    useAccessibilityFeatures(
      tester,
      const FakeAccessibilityFeatures(accessibleNavigation: true),
    );
  }

  await tester.pumpWidget(
    inApp(
      VideoGestureControlLayer(
        child: PlayerOverlay(
          data: data,
          commands: commands ?? CallbackPlayerCommands(),
        ),
      ),
    ),
  );
  await waitForControls(tester);
}

/// Pumps the overlay in the app's theme and lets it take the focus.
Future<void> _pumpOverlay(
  WidgetTester tester, {
  Size? window,
  PlayerCommands? commands,
  PlayerOverlayData data = const PlayerOverlayData(status: samplePlayback),
}) async {
  if (window != null) useViewSize(tester, window);
  await tester.pumpWidget(
    inApp(
      PlayerOverlay(data: data, commands: commands ?? CallbackPlayerCommands()),
    ),
  );
  await tester.pump();
}

Offset _emptyVideoArea(WidgetTester tester) {
  final area = tester.getRect(find.byType(PlayerOverlay));
  return Offset(area.center.dx, area.top + area.height * 0.3);
}

Future<void> _tapAt(WidgetTester tester, Offset position) async {
  await tester.tapAt(position);
  await tester.pump();
  await tester.pump(AppDurations.doubleTapDelay);
  await waitForControls(tester);
}

/// Spreads two fingers by [distance], or closes them when negative.
Future<void> _pinch(WidgetTester tester, double distance) async {
  final centre = _emptyVideoArea(tester);
  const finger = Offset(120, 0);
  final left = await tester.startGesture(centre - finger);
  final right = await tester.startGesture(centre + finger);
  for (var step = 0; step < 4; step++) {
    await left.moveBy(Offset(-distance / 8, 0));
    await right.moveBy(Offset(distance / 8, 0));
  }
  await left.up();
  await right.up();
  await waitForControls(tester);
}

const _buttons = [
  'Back',
  'VR',
  'Back 10 seconds',
  'Pause',
  'Forward 10 seconds',
  'Quality: 720p',
  'Subtitles',
  'Audio',
  'Picture in picture',
  'Fullscreen',
];

void _expectLabelledButtons() {
  for (final label in _buttons) {
    final buttons = find.semantics.byLabel(label);
    expect(buttons, findsOne, reason: label);
    expect(
      buttons.evaluate().single,
      isSemantics(
        label: label,
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
      reason: label,
    );
  }
}

void main() {
  group('filling the window', () {
    testWidgets('a pinch zooms the video in, the opposite one fits it back', (
      tester,
    ) async {
      final fills = <bool>[];
      await _pumpOverlay(
        tester,
        window: _phoneOnItsSide,
        commands: CallbackPlayerCommands(onFillsScreen: fills.add),
      );
      await waitForControls(tester);

      await _pinch(tester, 160);
      expect(fills, [true]);

      await _pinch(tester, -160);
      expect(fills, [true, false]);
    });

    testWidgets('fullscreen is a command of its own', (tester) async {
      final fills = <bool>[];
      var toggles = 0;
      await _pumpOverlay(
        tester,
        commands: CallbackPlayerCommands(
          onFillsScreen: fills.add,
          onToggleFullscreen: () => toggles++,
        ),
      );
      await waitForControls(tester);

      await tester.tap(find.byIcon(Icons.fullscreen));
      await tester.pump();

      expect(toggles, 1);
      expect(fills, isEmpty);
    });
  });

  group('panel tap zone', () {
    setUpAll(loadInter);

    // The panel's height differs with each of these.
    for (final window in const [
      _phone,
      Size(360, 640),
      _phoneOnItsSide,
      _tablet,
      _desktop,
    ]) {
      Future<Rect> pumpPanel(WidgetTester tester) async {
        await _pumpOverlay(tester, window: window);
        await waitForControls(tester);
        expect(_showControlsButton, findsNothing);
        final controls = tester.widget<PlayerControls>(
          find.byType(PlayerControls),
        );
        return tester.getRect(find.byKey(controls.panelKey!));
      }

      final size = '${window.width.toInt()}x${window.height.toInt()}';

      testWidgets('$size: a tap between the controls of the panel keeps them', (
        tester,
      ) async {
        final panel = await pumpPanel(tester);

        await tester.tapAt(Offset(panel.center.dx, panel.top + 1));
        await tester.pump();
        expect(_showControlsButton, findsNothing);

        await tester.tapAt(Offset(panel.center.dx, panel.bottom - 1));
        await tester.pump();
        expect(_showControlsButton, findsNothing);
      });

      testWidgets('$size: a tap right above the panel hides the controls', (
        tester,
      ) async {
        final panel = await pumpPanel(tester);

        await tester.tapAt(Offset(panel.center.dx, panel.top - 1));
        await tester.pump();

        expect(_showControlsButton, findsOne);
      });
    }
  });

  group('hiding', () {
    testWidgets('the controls of a paused film stay until the viewer hides '
        'them', (tester) async {
      await _pumpPlayer(
        tester,
        data: PlayerOverlayData(
          status: samplePlayback.copyWith(playing: false),
        ),
      );
      await waitForAutoHide(tester);
      expect(_showControlsButton, findsNothing);

      await _tapAt(tester, _emptyVideoArea(tester));
      expect(_showControlsButton, findsOne);
    });

    testWidgets('the controls stay while the timeline is dragged', (
      tester,
    ) async {
      await _pumpPlayer(tester);
      final slider = tester.getRect(find.byType(AppSlider));
      final drag = await tester.startGesture(slider.center);
      await drag.moveBy(const Offset(40, 0));

      await waitForAutoHide(tester);
      expect(_showControlsButton, findsNothing);

      await drag.up();
      await waitForAutoHide(tester);
      expect(_showControlsButton, findsOne);
    });

    testWidgets('the controls hide again after the phone turned under a finger '
        'on the timeline', (tester) async {
      await _pumpOverlay(tester, window: _phone);
      await waitForControls(tester);
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(AppSlider)),
      );
      await finger.moveBy(const Offset(40, 0));
      await tester.pump();

      useViewSize(tester, _phoneOnItsSide);
      await tester.pump();
      await finger.up();
      await waitForAutoHide(tester);

      expect(find.byType(PlayerControls), findsNothing);
    });

    testWidgets('the controls stay while a menu is open', (tester) async {
      await _pumpPlayer(tester);
      await tester.tap(_control('Audio'));
      await tester.pumpAndSettle();

      await waitForAutoHide(tester);
      expect(find.byType(PlayerControls), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(_control('Audio'), findsOneWidget);

      await waitForAutoHide(tester);
      expect(_showControlsButton, findsOne);
    });
  });

  group('hidden controls', () {
    testWidgets('tapping the centre only shows them while the film plays', (
      tester,
    ) async {
      var toggles = 0;
      await _pumpPlayer(
        tester,
        commands: CallbackPlayerCommands(onPlayPause: () => toggles++),
      );
      await waitForAutoHide(tester);
      expect(find.semantics.byLabel('Back'), findsNothing);
      final centre = tester.getCenter(find.byType(PlayerOverlay));

      await _tapAt(tester, centre);
      expect(toggles, 0);
      expect(find.semantics.byLabel('Back'), findsOne);
      expect(_showControlsButton, findsNothing);

      await _tapAt(tester, centre);
      expect(toggles, 1);
    });

    testWidgets('tapping the centre only shows them while the film is paused', (
      tester,
    ) async {
      var toggles = 0;
      await _pumpPlayer(
        tester,
        data: PlayerOverlayData(
          status: samplePlayback.copyWith(playing: false),
        ),
        commands: CallbackPlayerCommands(onPlayPause: () => toggles++),
      );
      await _tapAt(tester, _emptyVideoArea(tester));
      expect(find.semantics.byLabel('Back'), findsNothing);
      final centre = tester.getCenter(find.byType(PlayerOverlay));

      // The status stays the same, so only the tap can bring the controls
      // back.
      await _tapAt(tester, centre);
      expect(toggles, 0);
      expect(find.semantics.byLabel('Back'), findsOne);

      await _tapAt(tester, centre);
      expect(toggles, 1);
    });

    testWidgets('a pointer tap on hidden controls still reaches the surface', (
      tester,
    ) async {
      await _pumpPlayer(tester);
      await waitForAutoHide(tester);
      expect(find.semantics.byLabel('Back'), findsNothing);

      await _tapAt(tester, _emptyVideoArea(tester));

      expect(find.semantics.byLabel('Back'), findsOne);
    });
  });

  testWidgets('a double tap skips back on the left half and forward on the '
      'right', (tester) async {
    final skips = <int>[];
    await _pumpPlayer(
      tester,
      commands: CallbackPlayerCommands(onSeekBy: skips.add),
    );
    final middle = _emptyVideoArea(tester);

    for (final offset in const [Offset(-100, 0), Offset(100, 0)]) {
      await tester.tapAt(middle + offset);
      await tester.tapAt(middle + offset);
      await waitForControls(tester);
    }

    expect(skips, [-skipSeconds, skipSeconds]);
  });

  testWidgets('double tap while controls are hidden seeks without revealing '
      'the full controls overlay', (tester) async {
    final skips = <int>[];
    await _pumpPlayer(
      tester,
      commands: CallbackPlayerCommands(onSeekBy: skips.add),
    );
    await waitForAutoHide(tester);
    expect(_showControlsButton, findsOne);

    final right = _emptyVideoArea(tester) + const Offset(100, 0);
    await tester.tapAt(right);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(right);
    await tester.pump();

    expect(skips, [skipSeconds]);
    expect(find.byType(SeekIndicator), findsOneWidget);
    expect(_showControlsButton, findsOne);
    expect(find.byType(PlayerControls), findsNothing);

    await tester.pump(const Duration(seconds: 1));
  });

  group('gestures other than a tap', () {
    // A finger that rests this long has already been reported as pressed.
    const restingTime = Duration(milliseconds: 150);

    testWidgets('a pinch that starts with a resting finger leaves the '
        'controls alone', (tester) async {
      await _pumpPlayer(tester);
      final videoArea = _emptyVideoArea(tester);

      final resting = await tester.startGesture(
        videoArea - const Offset(20, 0),
      );
      await tester.pump(restingTime);
      final spreading = await tester.startGesture(
        videoArea + const Offset(20, 0),
      );
      await spreading.moveBy(const Offset(100, 0));
      await resting.up();
      await spreading.up();
      await waitForControls(tester);

      expect(_showControlsButton, findsNothing);
    });

    testWidgets('a slow volume drag leaves the controls alone', (tester) async {
      await _pumpPlayer(tester);
      final area = tester.getRect(find.byType(PlayerOverlay));

      final drag = await tester.startGesture(
        Offset(area.right - 20, area.top + area.height * 0.3),
      );
      await tester.pump(restingTime);
      await drag.moveBy(const Offset(0, -100));
      await drag.up();
      await waitForControls(tester);

      expect(_showControlsButton, findsNothing);
      // Lets the volume indicator fade out.
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('keyboard', () {
    setUpAll(loadInter);

    for (final key in [
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.select,
      LogicalKeyboardKey.gameButtonA,
    ]) {
      testWidgets('${key.keyLabel} on the focused seek bar toggles playback', (
        tester,
      ) async {
        var toggles = 0;
        await _pumpOverlay(
          tester,
          commands: CallbackPlayerCommands(onPlayPause: () => toggles++),
        );
        await focusSeekBar(tester);

        await tester.sendKeyEvent(key);
        await tester.pump();

        expect(toggles, 1);
      });
    }

    testWidgets('a held arrow on the focused seek bar seeks once, on release', (
      tester,
    ) async {
      final seeks = <Duration>[];
      await _pumpOverlay(
        tester,
        commands: CallbackPlayerCommands(onSeekTo: seeks.add),
      );
      await focusSeekBar(tester);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(seeks, isEmpty);

      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();

      // 36 s of 596 s, plus two steps of 2 % each.
      expect(seeks, [const Duration(seconds: 60)]);
    });

    testWidgets('with the overlay focused, arrows seek in 2 s steps', (
      tester,
    ) async {
      final relativeSeeks = <int>[];
      await _pumpOverlay(
        tester,
        commands: CallbackPlayerCommands(onSeekBy: relativeSeeks.add),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);

      expect(relativeSeeks, [-2, 2]);
    });

    testWidgets('a held arrow keeps seeking until it is released', (
      tester,
    ) async {
      final relativeSeeks = <int>[];
      await _pumpOverlay(
        tester,
        commands: CallbackPlayerCommands(onSeekBy: relativeSeeks.add),
      );

      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(RepeatSeekController.interval * 3);
      expect(relativeSeeks, List.filled(4, arrowSeekSeconds));

      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(seconds: 1));
      expect(relativeSeeks, hasLength(4));
    });

    testWidgets('with the controls hidden, arrows seek', (tester) async {
      final relativeSeeks = <int>[];
      await _pumpOverlay(
        tester,
        commands: CallbackPlayerCommands(onSeekBy: relativeSeeks.add),
      );
      await waitForAutoHide(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);

      expect(relativeSeeks, [-2]);
    });

    testWidgets('the skip badge names the 2 s an arrow moved', (tester) async {
      await _pumpOverlay(tester);
      await waitForAutoHide(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(SeekIndicator),
          matching: find.text('2 s'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('on a focused button, Left and Right move between the buttons '
        'without seeking', (tester) async {
      final relativeSeeks = <int>[];
      await _pumpOverlay(
        tester,
        commands: CallbackPlayerCommands(onSeekBy: relativeSeeks.add),
      );
      await _focusControl(tester, 'Pause');

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(focusIsIn(_control('Forward 10 seconds')), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(focusIsIn(_control('Pause')), isTrue);

      expect(relativeSeeks, isEmpty);
    });

    testWidgets('moving between the buttons keeps the controls up, and Enter '
        'presses the focused one', (tester) async {
      final relativeSeeks = <int>[];
      var toggles = 0;
      await _pumpOverlay(
        tester,
        commands: CallbackPlayerCommands(
          onSeekBy: relativeSeeks.add,
          onPlayPause: () => toggles++,
        ),
      );
      await _focusControl(tester, 'Pause');

      for (final key in [
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowRight,
      ]) {
        await tester.pump(const Duration(seconds: 2));
        await tester.sendKeyEvent(key);
        await tester.pump();
      }
      await tester.pump(const Duration(seconds: 2));

      expect(find.byType(PlayerControls), findsOneWidget);
      expect(focusIsIn(_control('Forward 10 seconds')), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(relativeSeeks, [skipSeconds]);
      expect(toggles, 0);
    });

    for (final window in const [_tablet, _desktop]) {
      testWidgets('at ${window.width.toInt()} dp wide, Right walks from the '
          'skip button through every preference', (tester) async {
        await _pumpOverlay(tester, window: window, data: _everything);
        await _focusControl(tester, 'Forward 10 seconds');

        for (final label in [
          'Quality: 720p',
          'Subtitles',
          'Audio',
          'Picture in picture',
          'Fullscreen',
        ]) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pump();
          expect(focusIsIn(_control(label)), isTrue, reason: label);
        }
      });
    }

    for (final (window, name) in const [
      (_phone, 'upright phone'),
      (_phoneOnItsSide, 'phone on its side'),
      (_tablet, 'tablet'),
      (_desktop, 'desktop'),
    ]) {
      testWidgets('$name: Tab visits every control once, in reading order', (
        tester,
      ) async {
        await _pumpOverlay(tester, window: window, data: _everything);

        for (final label in ['Back', 'VR']) {
          await pressTab(tester);
          expect(focusIsIn(_control(label)), isTrue, reason: label);
        }
        await pressTab(tester);
        expect(focusIsIn(find.byType(AppSlider)), isTrue);
        for (final label in _buttons.skip(2)) {
          await pressTab(tester);
          expect(focusIsIn(_control(label)), isTrue, reason: label);
        }
      });

      testWidgets('$name: arrows alone reach the timeline, the transport and '
          'the preferences', (tester) async {
        await _pumpOverlay(tester, window: window, data: _everything);
        await _focusControl(tester, 'Pause');

        final vertical = window == _phoneOnItsSide
            ? LogicalKeyboardKey.arrowDown
            : LogicalKeyboardKey.arrowUp;
        await tester.sendKeyEvent(vertical);
        await tester.pump();
        expect(focusIsIn(find.byType(AppSlider)), isTrue);

        final preferences = _buttons.skip(5).map(_control);
        for (var i = 0; i < 6; i++) {
          if (preferences.any(focusIsIn)) break;
          await tester.sendKeyEvent(
            i.isEven
                ? LogicalKeyboardKey.arrowDown
                : LogicalKeyboardKey.arrowRight,
          );
          await tester.pump();
        }
        expect(preferences.any(focusIsIn), isTrue);
      });

      testWidgets('$name: Down from fullscreen stays on the controls', (
        tester,
      ) async {
        await _pumpOverlay(tester, window: window, data: _everything);
        await _focusControl(tester, 'Fullscreen');

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();

        final focused = FocusManager.instance.primaryFocus!;
        expect(
          focused.context!.findAncestorWidgetOfExactType<PlayerControlOrder>(),
          isNotNull,
        );
      });
    }

    testWidgets('on a focused button, Up moves to the seek bar', (
      tester,
    ) async {
      await _pumpOverlay(tester);
      await _focusControl(tester, 'Back 10 seconds');

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();

      expect(focusIsIn(find.byType(AppSlider)), isTrue);
      expect(find.byType(PlayerControls), findsOneWidget);
    });

    testWidgets('Up with the controls hidden shows them and focuses the '
        'play button', (tester) async {
      await _pumpOverlay(tester);
      await waitForAutoHide(tester);
      expect(_control('Pause'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();

      expect(focusIsIn(_control('Pause')), isTrue);
    });

    testWidgets('controls that hide with a button focused leave the keys to '
        'the player', (tester) async {
      final relativeSeeks = <int>[];
      await _pumpOverlay(
        tester,
        commands: CallbackPlayerCommands(onSeekBy: relativeSeeks.add),
      );
      await _focusControl(tester, 'Forward 10 seconds');
      await waitForAutoHide(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      expect(relativeSeeks, [-2]);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(focusIsIn(_control('Pause')), isTrue);
    });
  });

  group('shortcuts', () {
    testWidgets('Z zooms the video and back in any window', (tester) async {
      final fills = <bool>[];
      final commands = CallbackPlayerCommands(onFillsScreen: fills.add);

      for (final fillsScreen in [false, true]) {
        await _pumpOverlay(
          tester,
          window: _desktop,
          commands: commands,
          data: PlayerOverlayData(
            status: samplePlayback,
            fillsScreen: fillsScreen,
          ),
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      }

      expect(fills, [true, false]);
    });

    testWidgets('F zooms where the window has no more room to take', (
      tester,
    ) async {
      final fills = <bool>[];
      await _pumpOverlay(
        tester,
        window: _phoneOnItsSide,
        commands: CallbackPlayerCommands(onFillsScreen: fills.add),
        data: const PlayerOverlayData(
          status: samplePlayback,
          fullscreenZooms: true,
        ),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);

      expect(fills, [true]);
    });

    testWidgets('F toggles fullscreen, M mutes, Up and Down change the volume '
        'of visible controls', (tester) async {
      final sent = <String>[];
      await _pumpOverlay(
        tester,
        commands: CallbackPlayerCommands(
          onToggleFullscreen: () => sent.add('fullscreen'),
          onToggleMute: () => sent.add('mute'),
          onAdjustVolume: (delta) => sent.add('volume $delta'),
        ),
      );
      await waitForControls(tester);

      for (final key in [
        LogicalKeyboardKey.keyF,
        LogicalKeyboardKey.keyM,
        LogicalKeyboardKey.arrowUp,
        LogicalKeyboardKey.arrowDown,
      ]) {
        await tester.sendKeyEvent(key);
      }

      expect(sent, ['fullscreen', 'mute', 'volume 10.0', 'volume -10.0']);
    });

    for (final (window, name) in const [
      (_phone, 'upright phone'),
      (_phoneOnItsSide, 'phone on its side'),
      (_tablet, 'tablet'),
      (_desktop, 'desktop'),
    ]) {
      testWidgets('$name: C opens the subtitles, and the choice is sent', (
        tester,
      ) async {
        final picked = <String?>[];
        await _pumpOverlay(
          tester,
          window: window,
          data: _everything,
          commands: CallbackPlayerCommands(onSubtitleTrack: picked.add),
        );
        await waitForControls(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final menu = find.byType(GlassSheet);
        expect(
          find.descendant(of: menu, matching: find.text('Subtitles')),
          findsOneWidget,
        );

        final option = find.text('English').hitTestable();
        expect(option, findsOneWidget);

        await tester.tap(option);
        await tester.pumpAndSettle();

        expect(picked, ['3']);
        expect(menu, findsNothing);
      });
    }

    testWidgets('C does nothing for a film without subtitles', (tester) async {
      await _pumpOverlay(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pump();

      expect(find.byType(GlassSheet), findsNothing);
    });
  });

  group('semantics', () {
    for (final (orientation, landscape) in [
      ('landscape', true),
      ('portrait', false),
    ]) {
      testWidgets(
        'visible controls are labelled 48 dp buttons ($orientation)',
        (tester) async {
          await _pumpPlayer(tester, landscape: landscape);

          _expectLabelledButtons();
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        },
      );
    }

    testWidgets('the seek bar is an adjustable slider valued '
        '"mm:ss of mm:ss"', (tester) async {
      final seeks = <int>[];
      await _pumpPlayer(
        tester,
        commands: CallbackPlayerCommands(onSeekBy: seeks.add),
      );

      final seek = find.semantics.byLabel('Seek');
      final node = seek.evaluate().single;
      expect(
        node,
        isSemantics(
          label: 'Seek',
          isSlider: true,
          value: '00:36 of 09:56',
          increasedValue: '00:46 of 09:56',
          decreasedValue: '00:26 of 09:56',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      expect(node.rect.height, greaterThanOrEqualTo(48));

      tester.semantics.increase(seek);
      tester.semantics.decrease(seek);
      expect(seeks, [10, -10]);

      await tester.pumpAndSettle();
    });

    testWidgets('hidden controls leave a labelled button that shows them', (
      tester,
    ) async {
      await _pumpPlayer(tester);
      await waitForAutoHide(tester);

      expect(find.semantics.byLabel('Back'), findsNothing);
      expect(
        _showControlsButton.evaluate().single,
        isSemantics(
          label: 'Show player controls',
          isButton: true,
          hasTapAction: true,
        ),
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      tester.semantics.tap(_showControlsButton);
      await tester.pump();
      await waitForControls(tester);

      expect(_showControlsButton, findsNothing);
      _expectLabelledButtons();
    });

    testWidgets('controls stay up while a screen reader is on', (tester) async {
      await _pumpPlayer(tester, screenReader: true);
      await waitForAutoHide(tester);

      expect(_showControlsButton, findsNothing);
      _expectLabelledButtons();
    });

    testWidgets(
      'tap to hide suppresses synthetic zero-delta and post-tap hover',
      (tester) async {
        await _pumpPlayer(tester);
        final target = _emptyVideoArea(tester);

        await tester.tapAt(target);
        await tester.pump();
        expect(_showControlsButton, findsOne);

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: target);
        addTearDown(mouse.removePointer);
        // Zero-delta hover right after tap must not reveal controls.
        await mouse.moveTo(target);
        await tester.pump();
        expect(_showControlsButton, findsOne);

        // Moving mouse while inside post-tap suppression window must not flicker.
        await mouse.moveBy(const Offset(12, 8));
        await tester.pump(AppDurations.playerPanel);
        expect(_showControlsButton, findsOne);

        // Once suppression expires, a real mouse move reveals controls again.
        await tester.pump(AppDurations.hoverSuppressAfterTap);
        await mouse.moveBy(const Offset(12, 8));
        await tester.pump();
        await waitForControls(tester);
        expect(_showControlsButton, findsNothing);
      },
    );
  });
}
