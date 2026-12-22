import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/presentation/features/player/models/player_tracks.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_overlay_data.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_preferences.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_commands.dart';
import 'package:filmbuster/presentation/widgets/app_focusable.dart';
import 'package:filmbuster/presentation/widgets/feedback/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/app.dart';
import '../../../../support/inter.dart';
import '../../../../support/player_overlay_harness.dart';
import '../../../../support/tap_area.dart';
import '../../../../support/test_view.dart';

const _source = PlayerSource(
  url: 'https://example.org/bbb-720.mp4',
  label: '720p',
);

const _english = MediaTrack(id: '1', title: 'English');
const _french = MediaTrack(id: '2', title: 'French');

Future<void> _pump(
  WidgetTester tester,
  PlayerOverlayData data, {
  PlayerCommands? commands,
  ValueChanged<bool>? onMenuOpenChanged,
}) {
  useViewSize(tester, const Size(1440, 900));
  return tester.pumpWidget(
    inApp(
      Align(
        alignment: Alignment.bottomRight,
        child: PlayerPreferences(
          data: data,
          commands: commands ?? CallbackPlayerCommands(),
          onMenuOpenChanged: onMenuOpenChanged ?? (_) {},
        ),
      ),
    ),
  );
}

/// The names of the commands on offer, from left to right.
List<String?> _offered(WidgetTester tester) => [
  for (final control in tester.widgetList<AppFocusable>(
    find.byType(AppFocusable),
  ))
    control.semanticLabel,
];

void main() {
  setUpAll(loadInter);

  testWidgets('a film with one version and no tracks offers only fullscreen', (
    tester,
  ) async {
    await _pump(tester, const PlayerOverlayData(status: samplePlayback));

    expect(_offered(tester), ['Fullscreen']);
  });

  testWidgets('a single audio track is no choice', (tester) async {
    await _pump(
      tester,
      const PlayerOverlayData(
        status: samplePlayback,
        tracks: PlayerTracks(audio: [_english]),
      ),
    );

    expect(_offered(tester), ['Fullscreen']);
  });

  testWidgets('everything the film and the platform support is offered', (
    tester,
  ) async {
    await _pump(
      tester,
      const PlayerOverlayData(
        status: samplePlayback,
        sources: [_source],
        currentSource: _source,
        tracks: PlayerTracks(audio: [_english, _french], subtitles: [_english]),
        supportsPip: true,
      ),
    );

    expect(_offered(tester), [
      'Quality: 720p',
      'Subtitles',
      'Audio',
      'Picture in picture',
      'Fullscreen',
    ]);
  });

  testWidgets('picture in picture and fullscreen send their commands', (
    tester,
  ) async {
    final sent = <String>[];
    await _pump(
      tester,
      const PlayerOverlayData(status: samplePlayback, supportsPip: true),
      commands: CallbackPlayerCommands(
        onEnterPip: () => sent.add('pip'),
        onToggleFullscreen: () => sent.add('fullscreen'),
      ),
    );

    await tester.tap(playerButton('Picture in picture'));
    await tester.tap(playerButton('Fullscreen'));

    expect(sent, ['pip', 'fullscreen']);
  });

  testWidgets('in fullscreen the button offers the way out', (tester) async {
    await _pump(
      tester,
      const PlayerOverlayData(status: samplePlayback, isFullscreen: true),
    );

    expect(_offered(tester), ['Exit fullscreen']);
    expect(find.byIcon(Icons.fullscreen_exit), findsOneWidget);
  });

  group('quality', () {
    testWidgets('names the bitrate cap when the server sets one', (
      tester,
    ) async {
      await _pump(
        tester,
        const PlayerOverlayData(
          status: samplePlayback,
          currentSource: _source,
          supportsBitrateCap: true,
          maxBitrate: 4000000,
        ),
      );

      expect(_offered(tester).first, 'Quality: 720p (4 Mbps)');
    });

    testWidgets('shows a spinner while the source switches and stays usable', (
      tester,
    ) async {
      final openings = <bool>[];
      await _pump(
        tester,
        const PlayerOverlayData(
          status: samplePlayback,
          sources: [_source],
          currentSource: _source,
          isSwitchingQuality: true,
        ),
        onMenuOpenChanged: openings.add,
      );
      expect(find.byType(AppLoadingIndicator), findsOneWidget);

      await tester.tap(find.text('720p'));
      await tester.pump();

      expect(openings, [true]);
    });

    testWidgets('is tappable across a full 48 dp', (tester) async {
      var openings = 0;
      await _pump(
        tester,
        const PlayerOverlayData(
          status: samplePlayback,
          sources: [_source],
          currentSource: _source,
        ),
        onMenuOpenChanged: (open) => openings += open ? 1 : 0,
      );
      final chip = tester.getRect(
        find.byWidgetPredicate(
          (w) => w is AppFocusable && w.semanticLabel == 'Quality: 720p',
        ),
      );
      expect(chip.height, greaterThanOrEqualTo(48));

      for (final corner in [
        chip.deflate(1).topLeft,
        chip.deflate(1).bottomRight,
      ]) {
        await tester.tapAt(corner);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
      }

      expect(openings, 2);
    });
  });

  testWidgets('each round button is tappable across a full 48 dp', (
    tester,
  ) async {
    var toggles = 0;
    await _pump(
      tester,
      const PlayerOverlayData(status: samplePlayback),
      commands: CallbackPlayerCommands(onToggleFullscreen: () => toggles++),
    );

    await expectWholeNodeTappable(tester, 'Fullscreen', () => toggles);
  });

  testWidgets('reports a menu from its opening until it has closed', (
    tester,
  ) async {
    final openings = <bool>[];
    await _pump(
      tester,
      const PlayerOverlayData(
        status: samplePlayback,
        tracks: PlayerTracks(subtitles: [_english]),
      ),
      onMenuOpenChanged: openings.add,
    );

    await tester.tap(playerButton('Subtitles'));
    await tester.pumpAndSettle();
    expect(openings, [true]);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(openings, [true, false]);
  });
}
