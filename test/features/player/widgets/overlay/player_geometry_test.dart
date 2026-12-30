import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/features/player/models/playback_status.dart';
import 'package:filmbuster/presentation/features/player/models/player_tracks.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_overlay_data.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_preferences.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_transport.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_backdrop.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_overlay.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_seek_bar.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_focusable.dart';
import 'package:filmbuster/presentation/widgets/app_logo.dart';
import 'package:filmbuster/presentation/widgets/glass_sheet.dart';
import 'package:filmbuster/presentation/widgets/glass_surface.dart';
import 'package:filmbuster/presentation/widgets/media_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/app.dart';
import '../../../../support/inter.dart';
import '../../../../support/player_overlay_harness.dart';
import '../../../../support/test_view.dart';

const _sources = [
  PlayerSource(url: 'https://example.org/sintel-818.mp4', label: '818p'),
  PlayerSource(url: 'https://example.org/sintel-480.mp4', label: '480p'),
  PlayerSource(url: 'https://example.org/sintel-360.mp4', label: '360p'),
];

const _film = TmdbMovie(
  id: 1,
  title: 'Sintel',
  releaseDate: '2010-09-27',
  genres: ['Animation'],
  posterPath: 'asset:assets/demo/images/sintel-poster.webp',
);

Future<void> _pump(
  WidgetTester tester,
  Size window, {
  double textScale = 1,
  PlaybackStatus status = samplePlayback,
}) async {
  useViewSize(tester, window);
  useTextScale(tester, textScale);
  await tester.pumpWidget(
    inApp(
      PlayerOverlay(
        data: PlayerOverlayData(
          status: status,
          movieTitle: _film.title,
          movie: _film,
          sources: _sources,
          currentSource: _sources.first,
          supportsPip: true,
          tracks: const PlayerTracks(
            audio: [
              MediaTrack(id: '1'),
              MediaTrack(id: '2'),
            ],
            subtitles: [MediaTrack(id: '3')],
          ),
        ),
        commands: CallbackPlayerCommands(),
      ),
    ),
  );
  await waitForControls(tester);
}

/// The frosted surface that holds the preferences.
Rect _panel(WidgetTester tester) => tester
    .widgetList<GlassSurface>(find.byType(GlassSurface))
    .map((surface) => tester.getRect(find.byWidget(surface)))
    .reduce((a, b) => a.bottom > b.bottom ? a : b);

Matcher _near(Rect rect) => within(distance: 2, from: rect);

void main() {
  setUpAll(loadInter);

  testWidgets('an upright phone stacks the controls under the video', (
    tester,
  ) async {
    await _pump(tester, const Size(390, 844));

    expect(
      tester.getRect(playerButton('Back')),
      _near(const Rect.fromLTWH(18, 48, 48, 48)),
    );
    expect(
      tester.getRect(find.byType(MediaImage)),
      _near(const Rect.fromLTWH(328, 42, 40, 60)),
    );
    expect(
      tester.getRect(find.byType(PlayerSeekBar)),
      _near(const Rect.fromLTWH(20, 402.1, 350, 48)),
    );
    expect(
      tester.getCenter(find.byType(PlayerTransport)).dx,
      moreOrLessEquals(195, epsilon: 2),
    );
    final pill = _panel(tester);
    expect(pill.height, moreOrLessEquals(54, epsilon: 2));
    expect(pill.center.dx, moreOrLessEquals(195, epsilon: 2));
    expect(pill.width, lessThan(350));
    await unmountApp(tester);
  });

  testWidgets('a wide window holds the controls on one surface', (
    tester,
  ) async {
    await _pump(tester, const Size(1440, 900));

    expect(_panel(tester), _near(const Rect.fromLTWH(24, 759, 1392, 123)));
    expect(
      tester.getRect(playerButton('Back')),
      _near(const Rect.fromLTWH(36, 57, 48, 48)),
    );
    expect(
      tester.getRect(find.byType(AppLogo)),
      _near(const Rect.fromLTWH(1244, 65, 145, 27)),
    );
    expect(tester.getCenter(find.byType(PlayerSeekBar)).dy, 786);
    expect(tester.getCenter(find.byType(PlayerTransport)).dy, 834);
    await unmountApp(tester);
  });

  testWidgets('a phone on its side keeps the transport in the middle and the '
      'preferences in the corner', (tester) async {
    await _pump(tester, const Size(844, 390));

    expect(
      tester.getRect(playerButton('Back')),
      _near(const Rect.fromLTWH(44, 12, 48, 48)),
    );
    expect(
      tester.getCenter(find.byType(PlayerTransport)),
      const Offset(422, 195),
    );
    expect(_panel(tester), _near(const Rect.fromLTWH(474, 320, 314, 52)));
    await unmountApp(tester);
  });

  for (final (window, menu) in const [
    (Size(390, 844), Rect.fromLTWH(0, 556, 390, 288)),
    (Size(1440, 900), Rect.fromLTWH(1078, 518, 258, 234)),
    (Size(844, 390), Rect.fromLTWH(554, 48, 236, 234)),
  ]) {
    testWidgets('at ${window.width.toInt()}x${window.height.toInt()} the '
        'quality menu opens in its place', (tester) async {
      await _pump(tester, window);

      await tester.tap(find.text('818p'));
      await tester.pumpAndSettle();

      // On a phone the surface reaches further down than the menu itself.
      final sheet = find.byType(BottomSheet).evaluate().isEmpty
          ? find.byType(GlassSheet)
          : find.byType(BottomSheet);
      expect(tester.getRect(sheet), _near(menu));
      await unmountApp(tester);
    });
  }

  for (final window in const [Size(1440, 900), Size(390, 844)]) {
    testWidgets('the time bubble at ${window.width.toInt()} dp is 80 by 36 and '
        'centred on the thumb', (tester) async {
      await _pump(tester, window);
      final bar = find.byType(PlayerSeekBar);

      final finger = await tester.startGesture(tester.getCenter(bar));
      await finger.moveBy(const Offset(-40, 0));
      await tester.pump();

      final bubble = tester.getRect(
        find.descendant(of: bar, matching: find.byType(GlassSurface)),
      );
      expect(bubble.size, const Size(80, 36));
      expect(
        bubble.center,
        within(distance: 2, from: tester.getCenter(bar) - const Offset(40, 40)),
      );
      await finger.up();
      await unmountApp(tester);
    });
  }

  for (final window in const [
    Size(320, 568),
    Size(390, 844),
    Size(568, 320),
    Size(844, 390),
    Size(1440, 900),
  ]) {
    testWidgets('nothing overflows at ${window.width.toInt()}x'
        '${window.height.toInt()} and double text size', (tester) async {
      await _pump(tester, window, textScale: 2);

      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  }

  for (final window in const [
    Size(320, 568),
    Size(360, 640),
    Size(390, 844),
    Size(568, 320),
    Size(844, 390),
    Size(768, 1024),
    Size(1440, 900),
  ]) {
    testWidgets('a long film fits at ${window.width.toInt()}x'
        '${window.height.toInt()} and the largest text size of iOS', (
      tester,
    ) async {
      await _pump(
        tester,
        window,
        textScale: 3.1,
        status: const PlaybackStatus(
          position: Duration(hours: 1, minutes: 23, seconds: 45),
          duration: Duration(hours: 2, minutes: 28, seconds: 56),
          playing: true,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(playerButton('Fullscreen').hitTestable(), findsOneWidget);
      await unmountApp(tester);
    });
  }

  testWidgets('high contrast makes the controls opaque', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(highContrast: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _pump(tester, const Size(1440, 900));

    expect(find.byType(BackdropFilter), findsNothing);
    await unmountApp(tester);
  });

  for (final includeSubtitles in [false, true]) {
    final count = includeSubtitles ? 7 : 6;
    testWidgets(
      'portrait pill fits all $count controls at 390x844 with zero clipping',
      (tester) async {
        useViewSize(tester, const Size(390, 844));
        useTextScale(tester, 1);
        await tester.pumpWidget(
          inApp(
            PlayerOverlay(
              data: PlayerOverlayData(
                status: samplePlayback,
                movieTitle: _film.title,
                movie: _film,
                sources: _sources,
                currentSource: _sources.first,
                supportsBitrateCap: true,
                maxBitrate: 0,
                showAmbientBlurToggle: true,
                ambientBlurEnabled: true,
                supportsAirPlay: true,
                supportsPip: true,
                tracks: PlayerTracks(
                  audio: const [
                    MediaTrack(id: '1'),
                    MediaTrack(id: '2'),
                  ],
                  subtitles: includeSubtitles
                      ? const [MediaTrack(id: '3')]
                      : const [],
                ),
              ),
              commands: CallbackPlayerCommands(),
            ),
          ),
        );
        await waitForControls(tester);

        final prefsScroll = find.ancestor(
          of: find.byType(PlayerPreferences),
          matching: find.byType(SingleChildScrollView),
        );
        final scrollState = tester.state<ScrollableState>(
          find.descendant(of: prefsScroll, matching: find.byType(Scrollable)),
        );
        expect(scrollState.position.maxScrollExtent, 0);

        final pill = _panel(tester);
        final buttons = find.descendant(
          of: find.byType(PlayerPreferences),
          matching: find.byType(AppFocusable),
        );
        expect(buttons, findsNWidgets(count));
        for (final el in buttons.evaluate()) {
          final r = tester.getRect(find.byWidget(el.widget));
          expect(r.left, greaterThanOrEqualTo(pill.left - 0.5));
          expect(r.right, lessThanOrEqualTo(pill.right + 0.5));
        }
        await unmountApp(tester);
      },
    );
  }

  testWidgets('PlayerBackdrop disables ambient reflection when turned off', (
    tester,
  ) async {
    useViewSize(tester, const Size(390, 844));
    await tester.pumpWidget(
      inApp(
        const PlayerBackdrop(
          movie: _film,
          videoFrame: Rect.fromLTWH(0, 120, 390, 220),
          enabled: false,
        ),
      ),
    );
    expect(
      tester
          .widget<ColoredBox>(
            find
                .descendant(
                  of: find.byType(PlayerBackdrop),
                  matching: find.byType(ColoredBox),
                )
                .first,
          )
          .color,
      AppColors.black,
    );
    expect(find.byType(MediaImage), findsNothing);

    await tester.pumpWidget(
      inApp(
        const PlayerBackdrop(
          movie: _film,
          videoFrame: Rect.fromLTWH(0, 120, 390, 220),
          enabled: true,
        ),
      ),
    );
    expect(
      tester
          .widget<ColoredBox>(
            find
                .descendant(
                  of: find.byType(PlayerBackdrop),
                  matching: find.byType(ColoredBox),
                )
                .first,
          )
          .color,
      AppColors.playerBackground,
    );
    expect(find.byType(MediaImage), findsOneWidget);
    await unmountApp(tester);
  });
}
