import 'package:filmbuster/presentation/features/player/models/player_tracks.dart';
import 'package:filmbuster/presentation/features/player/widgets/track_menu.dart';
import 'package:filmbuster/presentation/widgets/selectable_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/focus.dart';
import '../../../support/player_overlay_harness.dart';

const _tracks = [
  MediaTrack(id: '1', title: 'English', language: 'en'),
  MediaTrack(id: '2', language: 'de'),
];

/// Pushes [menu] as a route, so choosing an option has something to close.
Future<void> _open(WidgetTester tester, Widget menu) async {
  await tester.pumpWidget(inApp(const SizedBox.expand()));
  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  navigator.push(
    MaterialPageRoute<void>(builder: (_) => Material(child: menu)),
  );
  await tester.pumpAndSettle();
}

Finder _row(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(SelectableRow));

Finder _checkMarkOf(String title) =>
    find.descendant(of: _row(title), matching: find.byIcon(Icons.check));

void main() {
  testWidgets('untitled tracks are numbered and show their language', (
    tester,
  ) async {
    await _open(
      tester,
      TrackMenu.audio(
        const PlayerTracks(audio: _tracks),
        CallbackPlayerCommands(),
      ),
    );

    expect(find.text('English'), findsOneWidget);
    expect(find.text('Track 2'), findsOneWidget);
    expect(find.text('Language: de'), findsOneWidget);
  });

  group('audio', () {
    testWidgets('the chosen track carries the only check mark and the focus', (
      tester,
    ) async {
      await _open(
        tester,
        TrackMenu.audio(
          const PlayerTracks(audio: _tracks, audioId: '2'),
          CallbackPlayerCommands(),
        ),
      );

      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(_checkMarkOf('Track 2'), findsOneWidget);
      expect(focusIsIn(_row('Track 2')), isTrue);
      expect(find.text('Off'), findsNothing);
    });

    testWidgets('choosing a track closes the menu and sends its id', (
      tester,
    ) async {
      final picked = <String>[];
      await _open(
        tester,
        TrackMenu.audio(
          const PlayerTracks(audio: _tracks, audioId: '1'),
          CallbackPlayerCommands(onAudioTrack: picked.add),
        ),
      );

      await tester.tap(find.text('Track 2'));
      await tester.pumpAndSettle();

      expect(picked, ['2']);
      expect(find.byType(TrackMenu), findsNothing);
    });
  });

  group('subtitles', () {
    testWidgets('choosing a track closes the menu and sends its id', (
      tester,
    ) async {
      final picked = <String?>[];
      await _open(
        tester,
        TrackMenu.subtitles(
          const PlayerTracks(subtitles: _tracks, subtitlesOff: true),
          CallbackPlayerCommands(onSubtitleTrack: picked.add),
        ),
      );

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(picked, ['1']);
      expect(find.byType(TrackMenu), findsNothing);
    });

    testWidgets('Off closes the menu and turns them off', (tester) async {
      final picked = <String?>[];
      await _open(
        tester,
        TrackMenu.subtitles(
          const PlayerTracks(subtitles: _tracks, subtitleId: '1'),
          CallbackPlayerCommands(onSubtitleTrack: picked.add),
        ),
      );
      expect(_checkMarkOf('English'), findsOneWidget);
      expect(_checkMarkOf('Off'), findsNothing);

      await tester.tap(find.text('Off'));
      await tester.pumpAndSettle();

      expect(picked, [null]);
      expect(find.byType(TrackMenu), findsNothing);
    });

    testWidgets('Off carries the check mark once they are off', (tester) async {
      await _open(
        tester,
        TrackMenu.subtitles(
          const PlayerTracks(subtitles: _tracks, subtitlesOff: true),
          CallbackPlayerCommands(),
        ),
      );

      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(_checkMarkOf('Off'), findsOneWidget);
    });
  });
}
