import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/presentation/features/player/models/playback_status.dart';
import 'package:filmbuster/presentation/features/player/models/player_tracks.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/playback_time.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_controls.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_overlay_data.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_preferences.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_stage.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_transport.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_seek_bar.dart';
import 'package:filmbuster/presentation/widgets/app_focusable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/app.dart';
import '../../../../support/inter.dart';
import '../../../../support/player_overlay_harness.dart';
import '../../../../support/test_view.dart';

const _source = PlayerSource(
  url: 'https://example.org/movie-1080.mp4',
  label: '1080p',
);

const _tracks = PlayerTracks(
  audio: [
    MediaTrack(id: '1', title: 'English'),
    MediaTrack(id: '2', title: 'French'),
  ],
  subtitles: [MediaTrack(id: '3', title: 'English')],
);

const _featureLength = PlaybackStatus(
  position: Duration(hours: 1, minutes: 23, seconds: 45),
  duration: Duration(hours: 2, minutes: 10, seconds: 8),
  playing: true,
);

const _portrait = Size(390, 844);
const _smallPortrait = Size(360, 640);
const _landscape = Size(844, 390);
const _tablet = Size(768, 1024);
const _desktop = Size(1440, 900);

const _windows = [_portrait, _smallPortrait, _landscape, _tablet, _desktop];

Future<void> _pump(
  WidgetTester tester, {
  required Size window,
  double textScale = 1,
  PlaybackStatus status = samplePlayback,
  Duration? pendingSeekTarget,
  bool switching = false,
}) async {
  useViewSize(tester, window);
  useTextScale(tester, textScale);

  await tester.pumpWidget(
    inApp(
      PlayerControls(
        data: PlayerOverlayData(
          status: status,
          currentSource: _source,
          sources: const [_source],
          isSwitchingQuality: switching,
          pendingSeekTarget: pendingSeekTarget,
          tracks: _tracks,
        ),
        commands: CallbackPlayerCommands(),
        onSeekDragChanged: (_) {},
        onMenuOpenChanged: (_) {},
      ),
    ),
  );
  await tester.pump();
}

final _time = find.byType(PlaybackTime);

void _expectTimeInFull(WidgetTester tester) {
  final paragraphs = tester.renderObjectList<RenderParagraph>(
    find.descendant(of: _time, matching: find.byType(RichText)),
  );
  expect(paragraphs, isNotEmpty);
  for (final paragraph in paragraphs) {
    expect(
      paragraph.size.width,
      greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity)),
      reason: '"${paragraph.text.toPlainText()}" is cut',
    );
  }
}

final _preferencesScroll = find.ancestor(
  of: find.byType(PlayerPreferences),
  matching: find.byType(SingleChildScrollView),
);

/// Where [button] is drawn: the row cuts off a preference scrolled past its
/// edge.
Rect _drawnRect(WidgetTester tester, Finder button) {
  final rect = tester.getRect(button);
  final scroll = find.ancestor(of: button, matching: _preferencesScroll);
  if (scroll.evaluate().isEmpty) return rect;
  final row = find.ancestor(of: scroll, matching: find.byType(ClipRect)).first;
  final clip = tester
      .widget<ClipRect>(row)
      .clipper!
      .getClip(tester.getSize(row))
      .shift(tester.getTopLeft(row));
  return rect.intersect(clip);
}

void _expectTimeClearOfButtons(WidgetTester tester) {
  final time = tester.getRect(_time);
  final buttons = find.byType(AppFocusable);
  expect(buttons, findsNWidgets(7), reason: '3 transport + 4 preferences');
  for (final button in buttons.evaluate()) {
    final rect = _drawnRect(tester, find.byWidget(button.widget));
    expect(
      time.overlaps(rect),
      isFalse,
      reason: 'time $time overlaps button $rect',
    );
  }
}

double _hiddenPreferencesWidth(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(
        of: _preferencesScroll,
        matching: find.byType(Scrollable),
      ),
    )
    .position
    .maxScrollExtent;

void main() {
  setUpAll(loadInter);

  group('arrangement', () {
    for (final window in [_portrait, _smallPortrait]) {
      testWidgets('at ${window.width.toInt()}x${window.height.toInt()} '
          'everything sits under the video', (tester) async {
        await _pump(tester, window: window);
        final videoBottom = PlayerStage.fit(window).videoFrame.bottom;

        final timeline = tester.getRect(find.byType(PlayerSeekBar));
        final time = tester.getRect(_time);
        final transport = tester.getRect(find.byType(PlayerTransport));
        final preferences = tester.getRect(find.byType(PlayerPreferences));
        expect(timeline.top, greaterThanOrEqualTo(videoBottom));
        expect(time.top, greaterThanOrEqualTo(timeline.bottom));
        expect(transport.top, greaterThanOrEqualTo(time.bottom));
        expect(transport.center.dx, window.width / 2);
        expect(preferences.top, greaterThanOrEqualTo(transport.bottom));
        expect(preferences.bottom, lessThanOrEqualTo(window.height));
      });
    }

    testWidgets('on a phone on its side the transport takes the middle of the '
        'video', (tester) async {
      await _pump(tester, window: _landscape);

      expect(
        tester.getCenter(find.byType(PlayerTransport)),
        _landscape.center(Offset.zero),
      );
      expect(
        tester.getRect(find.byType(PlayerSeekBar)).top,
        greaterThan(tester.getRect(find.byType(PlayerTransport)).bottom),
      );
    });

    for (final window in [_tablet, _desktop]) {
      testWidgets('at ${window.width.toInt()}x${window.height.toInt()} one row '
          'under the timeline holds every control', (tester) async {
        await _pump(tester, window: window);

        final timeline = tester.getRect(find.byType(PlayerSeekBar));
        final transport = tester.getRect(find.byType(PlayerTransport));
        final time = tester.getRect(_time);
        final preferences = tester.getRect(find.byType(PlayerPreferences));
        expect(timeline.center.dy, lessThan(transport.top));
        expect(time.center.dy, transport.center.dy);
        expect(preferences.center.dy, transport.center.dy);
        expect(transport.right, lessThan(time.left));
        expect(time.right, lessThan(preferences.left));
        expect(preferences.right, lessThanOrEqualTo(window.width));
      });
    }
  });

  for (final window in _windows) {
    final size = '${window.width.toInt()}x${window.height.toInt()}';

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('$size, text scale $scale: the time is shown in full and '
          'clear of the buttons', (tester) async {
        await _pump(tester, window: window, textScale: scale);

        expect(tester.takeException(), isNull);
        _expectTimeInFull(tester);
        _expectTimeClearOfButtons(tester);
      });
    }

    testWidgets('$size: a feature film shows its time in full and every '
        'preference without scrolling', (tester) async {
      await _pump(tester, window: window, status: _featureLength);

      _expectTimeInFull(tester);
      expect(_hiddenPreferencesWidth(tester), 0);
    });
  }

  testWidgets('the time stays clear of the buttons while the source switches', (
    tester,
  ) async {
    await _pump(tester, window: _landscape, textScale: 1.3, switching: true);

    _expectTimeInFull(tester);
    _expectTimeClearOfButtons(tester);
  });

  testWidgets('screen readers hear the time as one label', (tester) async {
    await _pump(tester, window: _portrait, textScale: 1.3);

    expect(find.bySemanticsLabel('00:36 of 09:56'), findsOneWidget);
  });

  testWidgets('the time is where the viewer asked to seek, until playback '
      'gets there', (tester) async {
    await _pump(
      tester,
      window: _portrait,
      pendingSeekTarget: const Duration(minutes: 5),
    );

    expect(find.bySemanticsLabel('05:00 of 09:56'), findsOneWidget);
  });
}
