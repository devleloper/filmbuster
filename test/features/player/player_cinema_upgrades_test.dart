import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/core/router/route_args.dart';
import 'package:filmbuster/data/local/app_preferences_impl.dart';
import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/models/playback_session.dart';
import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_bloc.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_event.dart';
import 'package:filmbuster/presentation/features/player/models/playback_status.dart';
import 'package:filmbuster/presentation/features/player/models/player_timings.dart';
import 'package:filmbuster/presentation/features/player/models/player_tracks.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_overlay_data.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_top_controls.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_overlay.dart';
import 'package:filmbuster/presentation/features/player/widgets/quality_selector_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/app.dart';
import '../../support/fake_playback_engine.dart';
import '../../support/player_overlay_harness.dart';
import '../../support/shared_preferences.dart';
import '../../support/test_view.dart';

class _MockCinemaRepository extends Mock implements CinemaRepository {}

const _fastTimings = PlayerTimings(
  firstFrame: Duration(milliseconds: 50),
  qualitySwitch: Duration(milliseconds: 50),
  stall: Duration(milliseconds: 50),
  seekCommitDelay: Duration(milliseconds: 10),
  engineCommand: Duration(milliseconds: 50),
  disposeGrace: Duration.zero,
  progressStep: Duration.zero,
  seekBudget: Duration(milliseconds: 50),
  reopenBudget: Duration(milliseconds: 50),
  recreateBudget: Duration(milliseconds: 50),
);

const _directSource = PlayerSource(
  url: 'https://cdn.example.com/sintel.mp4',
  label: '1080p',
);

const _streamSource = PlayerSource(
  url: 'https://media.home.arpa/api/v1/stream/src-1',
  label: 'Library',
);

const _playing = PlaybackStatus(
  playing: true,
  position: Duration(minutes: 2),
  duration: Duration(minutes: 20),
  width: 1920,
  height: 1080,
);

PlaybackSession _session({
  String id = 'sess-1',
  String url = 'https://media.home.arpa/api/v1/stream/signed-1',
}) => PlaybackSession(
  id: id,
  sourceId: 'src-1',
  mode: PlaybackMode.remux,
  delivery: SourceDelivery.progressive,
  directUrl: Uri.parse(url),
  expiresAt: DateTime.utc(2026, 12, 9),
  audioTracks: const [
    AudioTrackInfo(
      id: 'a0',
      label: 'English',
      lang: 'en',
      channels: 2,
      codec: 'aac',
    ),
    AudioTrackInfo(
      id: 'a1',
      label: 'French',
      lang: 'fr',
      channels: 2,
      codec: 'aac',
    ),
  ],
  subtitles: [
    SubtitleTrackInfo(
      id: 'sub-en',
      label: 'English',
      lang: 'en',
      format: SubtitleFormat.webvtt,
      url: Uri.parse('https://media.home.arpa/api/v1/subtitles/en.vtt'),
    ),
  ],
);

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 25));

void main() {
  setUpAll(() {
    registerFallbackValue(PlaybackProfile.nativeMpv);
  });

  group('iOS single-tap Play resume regression', () {
    test(
      'resumes on first tap when engine playing flag lags behind paused UI state',
      () async {
        final engine = FakePlaybackEngine();
        final bloc = PlayerBloc(
          args: const PlayerRouteArgs(
            source: _directSource,
            sources: [_directSource],
            movieTitle: 'Sintel',
          ),
          engine: engine,
          timings: _fastTimings,
        );

        bloc.add(const PlayerStarted());
        await _settle();
        engine.report(_playing);
        await _settle();

        // User taps Pause; simulate native engine not yet flipping its cached playing flag.
        bloc.add(const PlayerPlayPauseToggled());
        await _settle();
        expect(engine.calls.last, 'pause');
        expect(bloc.state.playback?.playing, isFalse);
        expect(engine.status.playing, isTrue);

        // Single tap to resume must immediately dispatch play().
        bloc.add(const PlayerPlayPauseToggled());
        await _settle();
        expect(engine.calls.last, 'play');
        expect(bloc.state.playback?.playing, isTrue);

        await bloc.close();
      },
    );
  });

  group('Server playback sessions, renewal, retries & tracks', () {
    late _MockCinemaRepository cinema;
    late FakePlaybackEngine engine;

    setUp(() {
      cinema = _MockCinemaRepository();
      engine = FakePlaybackEngine();
      when(() => cinema.deletePlaybackSession(any())).thenAnswer((_) async {});
    });

    test(
      'opens server playback session on start and deletes it on close',
      () async {
        when(
          () => cinema.createPlaybackSession(
            sourceId: 'src-1',
            profile: any(named: 'profile'),
            startAt: any(named: 'startAt'),
            audioTrackId: any(named: 'audioTrackId'),
            maxBitrate: any(named: 'maxBitrate'),
          ),
        ).thenAnswer((_) async => _session());

        final bloc = PlayerBloc(
          args: const PlayerRouteArgs(
            source: _streamSource,
            sources: [_streamSource],
            movieTitle: 'Sintel',
            movieId: 45745,
            sourceId: 'src-1',
            isServerStream: true,
            initialPosition: Duration(minutes: 3),
          ),
          engine: engine,
          timings: _fastTimings,
          cinemaRepository: cinema,
          profile: PlaybackProfile.nativeMpv,
        );

        bloc.add(const PlayerStarted());
        await _settle();
        engine.report(_playing.copyWith(position: const Duration(minutes: 3)));
        await _settle();

        verify(
          () => cinema.createPlaybackSession(
            sourceId: 'src-1',
            profile: PlaybackProfile.nativeMpv,
            startAt: 180.0,
          ),
        ).called(1);
        expect(
          engine.calls,
          contains(
            'open https://media.home.arpa/api/v1/stream/signed-1 0:03:00.000000',
          ),
        );

        await bloc.close();
        verify(() => cinema.deletePlaybackSession('sess-1')).called(1);
      },
    );

    test(
      'transparently renews expired signed URL on 403 error at current position',
      () async {
        var calls = 0;
        when(
          () => cinema.createPlaybackSession(
            sourceId: 'src-1',
            profile: any(named: 'profile'),
            startAt: any(named: 'startAt'),
            audioTrackId: any(named: 'audioTrackId'),
            maxBitrate: any(named: 'maxBitrate'),
          ),
        ).thenAnswer((_) async {
          calls++;
          return _session(
            id: 'sess-$calls',
            url: 'https://media.home.arpa/api/v1/stream/signed-$calls',
          );
        });

        final bloc = PlayerBloc(
          args: const PlayerRouteArgs(
            source: _streamSource,
            sources: [_streamSource],
            movieTitle: 'Sintel',
            sourceId: 'src-1',
            isServerStream: true,
          ),
          engine: engine,
          timings: _fastTimings,
          cinemaRepository: cinema,
          profile: PlaybackProfile.nativeMpv,
        );

        bloc.add(const PlayerStarted());
        await _settle();
        engine.report(_playing.copyWith(position: const Duration(minutes: 5)));
        await _settle();

        engine.reportError('HTTP error 403 Forbidden: source-link-expired');
        await _settle();

        expect(calls, 2);
        expect(bloc.state.failure, isNull);
        expect(
          engine.calls,
          contains(
            'open https://media.home.arpa/api/v1/stream/signed-2 0:05:00.000000',
          ),
        );

        await bloc.close();
      },
    );

    test(
      'shows waiting pill and retries when server returns 503 source-not-ready',
      () async {
        var attempt = 0;
        when(
          () => cinema.createPlaybackSession(
            sourceId: 'src-1',
            profile: any(named: 'profile'),
            startAt: any(named: 'startAt'),
            audioTrackId: any(named: 'audioTrackId'),
            maxBitrate: any(named: 'maxBitrate'),
          ),
        ).thenAnswer((_) async {
          attempt++;
          if (attempt == 1) {
            throw const ServerFailure(
              message: 'Not ready',
              statusCode: 503,
              problemType: ProblemTypes.sourceNotReady,
            );
          }
          return _session();
        });

        final bloc = PlayerBloc(
          args: const PlayerRouteArgs(
            source: _streamSource,
            sources: [_streamSource],
            movieTitle: 'Sintel',
            sourceId: 'src-1',
            isServerStream: true,
          ),
          engine: engine,
          timings: _fastTimings,
          cinemaRepository: cinema,
          profile: PlaybackProfile.nativeMpv,
          notReadyRetryDelay: const Duration(milliseconds: 15),
        );

        final waitingMessages = <String?>[];
        final sub = bloc.stream.listen(
          (s) => waitingMessages.add(s.waitingMessage),
        );

        bloc.add(const PlayerStarted());
        await Future<void>.delayed(const Duration(milliseconds: 60));

        expect(attempt, 2);
        expect(waitingMessages, contains('Getting the file ready…'));
        expect(bloc.state.failure, isNull);

        await sub.cancel();
        await bloc.close();
      },
    );

    test(
      'selects external WebVTT subtitle, turns subtitles Off, switches server audio track & bitrate cap',
      () async {
        when(
          () => cinema.createPlaybackSession(
            sourceId: 'src-1',
            profile: any(named: 'profile'),
            startAt: any(named: 'startAt'),
            audioTrackId: any(named: 'audioTrackId'),
            maxBitrate: any(named: 'maxBitrate'),
          ),
        ).thenAnswer((_) async => _session());

        final bloc = PlayerBloc(
          args: const PlayerRouteArgs(
            source: _streamSource,
            sources: [_streamSource],
            movieTitle: 'Sintel',
            sourceId: 'src-1',
            isServerStream: true,
          ),
          engine: engine,
          timings: _fastTimings,
          cinemaRepository: cinema,
          supportsBitrateCap: true,
          profile: PlaybackProfile.webChromium,
        );

        bloc.add(const PlayerStarted());
        await _settle();
        engine.report(_playing);
        await _settle();

        // External WebVTT subtitle from session.
        bloc.add(const PlayerSubtitleTrackSelected('sub-en'));
        await _settle();
        expect(
          engine.calls,
          contains(
            'selectExternalSubtitleTrack https://media.home.arpa/api/v1/subtitles/en.vtt',
          ),
        );

        // Turning subtitles off.
        bloc.add(const PlayerSubtitleTrackSelected(null));
        await _settle();
        expect(engine.calls.last, 'selectSubtitleTrack null');
        expect(bloc.state.tracks.subtitlesOff, isTrue);

        // Switching server audio track reopens session with audioTrackId.
        bloc.add(const PlayerAudioTrackSelected('a1'));
        await _settle();
        verify(
          () => cinema.createPlaybackSession(
            sourceId: 'src-1',
            profile: PlaybackProfile.webChromium,
            startAt: 120.0,
            audioTrackId: 'a1',
          ),
        ).called(1);

        // Selecting bitrate cap reopens session with maxBitrate.
        bloc.add(const PlayerBitrateCapSelected(4000000));
        await _settle();
        expect(bloc.state.maxBitrate, 4000000);
        verify(
          () => cinema.createPlaybackSession(
            sourceId: 'src-1',
            profile: PlaybackProfile.webChromium,
            startAt: 120.0,
            audioTrackId: 'a1',
            maxBitrate: 4000000,
          ),
        ).called(1);

        await bloc.close();
      },
    );

    test(
      'HLS session reports full movie duration, seeks locally within generated window, and reopens server session on distant seek',
      () async {
        PlaybackSession hlsSession(String id, String suffix) => PlaybackSession(
          id: id,
          sourceId: 'library.abc_0',
          mode: PlaybackMode.remux,
          delivery: SourceDelivery.hls,
          hlsUrl: Uri.parse(
            'https://media.home.arpa/api/v1/playback/$id/master.m3u8?v=$suffix',
          ),
          durationSeconds: 3600,
          expiresAt: DateTime.utc(2026, 12, 9),
        );

        var sessionCount = 0;
        when(
          () => cinema.createPlaybackSession(
            sourceId: 'library.abc_0',
            profile: any(named: 'profile'),
            startAt: any(named: 'startAt'),
            audioTrackId: any(named: 'audioTrackId'),
            maxBitrate: any(named: 'maxBitrate'),
          ),
        ).thenAnswer((_) async {
          sessionCount++;
          return hlsSession('pb-$sessionCount', '$sessionCount');
        });

        final bloc = PlayerBloc(
          args: const PlayerRouteArgs(
            source: _streamSource,
            sources: [_streamSource],
            movieTitle: 'Sintel MKV',
            sourceId: 'library.abc_0',
            isServerStream: true,
          ),
          engine: engine,
          timings: _fastTimings,
          cinemaRepository: cinema,
          profile: PlaybackProfile.webChromium,
        );

        bloc.add(const PlayerStarted());
        await _settle();

        // Engine only knows 30s of generated EVENT HLS segments so far,
        // but PlayerBloc must expose the full 60-minute movie duration.
        engine.report(
          const PlaybackStatus(
            playing: true,
            position: Duration(seconds: 10),
            duration: Duration(seconds: 30),
            buffer: Duration(seconds: 30),
            width: 1920,
            height: 1080,
          ),
        );
        await _settle();
        expect(bloc.state.playback?.duration, const Duration(hours: 1));
        expect(bloc.state.playback?.position, const Duration(seconds: 10));

        // Seeking inside the already-generated 30s window stays local (no new session).
        bloc.add(const PlayerSeekRequested(Duration(seconds: 20)));
        await _settle();
        engine.report(
          const PlaybackStatus(
            playing: true,
            position: Duration(seconds: 20),
            duration: Duration(seconds: 30),
            buffer: Duration(seconds: 30),
            width: 1920,
            height: 1080,
          ),
        );
        await _settle();
        expect(sessionCount, 1);

        // Seeking far forward to 30:00 (beyond 30s buffer) reopens the server
        // HLS session at startAt=1800 and opens the engine at Duration.zero.
        bloc.add(const PlayerSeekRequested(Duration(minutes: 30)));
        await _settle();
        engine.report(
          const PlaybackStatus(
            playing: true,
            position: Duration(seconds: 4),
            duration: Duration(seconds: 12),
            buffer: Duration(seconds: 12),
            width: 1920,
            height: 1080,
          ),
        );
        await _settle();

        expect(sessionCount, 2);
        verify(
          () => cinema.createPlaybackSession(
            sourceId: 'library.abc_0',
            profile: PlaybackProfile.webChromium,
            startAt: 1800.0,
          ),
        ).called(1);
        verify(() => cinema.deletePlaybackSession('pb-1')).called(1);
        expect(
          engine.calls,
          contains(
            'open https://media.home.arpa/api/v1/playback/pb-2/master.m3u8?v=2 '
            '0:00:00.000000',
          ),
        );
        // Effective position reflects offset (30:00) + local HLS position (00:04).
        expect(
          bloc.state.playback?.position,
          const Duration(minutes: 30, seconds: 4),
        );
        expect(bloc.state.playback?.duration, const Duration(hours: 1));

        await bloc.close();
      },
    );

    test(
      'resuming an HLS session from initialPosition opens engine at zero without double-seeking',
      () async {
        when(
          () => cinema.createPlaybackSession(
            sourceId: 'library.resume_0',
            profile: any(named: 'profile'),
            startAt: 600.0,
            audioTrackId: any(named: 'audioTrackId'),
            maxBitrate: any(named: 'maxBitrate'),
          ),
        ).thenAnswer(
          (_) async => PlaybackSession(
            id: 'pb-resume',
            sourceId: 'library.resume_0',
            mode: PlaybackMode.remux,
            delivery: SourceDelivery.hls,
            hlsUrl: Uri.parse(
              'https://media.home.arpa/api/v1/playback/pb-resume/master.m3u8',
            ),
            durationSeconds: 3600,
            expiresAt: DateTime.utc(2026, 12, 9),
          ),
        );

        final bloc = PlayerBloc(
          args: const PlayerRouteArgs(
            source: _streamSource,
            sources: [_streamSource],
            movieTitle: 'Sintel MKV',
            sourceId: 'library.resume_0',
            isServerStream: true,
            initialPosition: Duration(minutes: 10),
          ),
          engine: engine,
          timings: _fastTimings,
          cinemaRepository: cinema,
          profile: PlaybackProfile.webChromium,
        );

        bloc.add(const PlayerStarted());
        await _settle();
        engine.report(
          const PlaybackStatus(
            playing: true,
            position: Duration(seconds: 2),
            duration: Duration(seconds: 12),
            width: 1920,
            height: 1080,
          ),
        );
        await _settle();

        expect(
          engine.calls,
          contains(
            'open https://media.home.arpa/api/v1/playback/pb-resume/master.m3u8 '
            '0:00:00.000000',
          ),
        );
        expect(
          bloc.state.playback?.position,
          const Duration(minutes: 10, seconds: 2),
        );

        await bloc.close();
      },
    );
  });

  group('Position persistence', () {
    test(
      'persists position periodically and on exit, and clears past 95% completion',
      () async {
        final prefs = AppPreferencesImpl(InMemorySharedPreferences());
        final engine = FakePlaybackEngine();
        final bloc = PlayerBloc(
          args: const PlayerRouteArgs(
            source: _directSource,
            sources: [_directSource],
            movieTitle: 'Sintel',
            movieId: 45745,
          ),
          engine: engine,
          timings: _fastTimings,
          preferences: prefs,
          mode: AppMode.demo,
          positionSaveInterval: const Duration(milliseconds: 20),
        );

        bloc.add(const PlayerStarted());
        await _settle();
        engine.report(
          const PlaybackStatus(
            playing: true,
            position: Duration(minutes: 4),
            duration: Duration(minutes: 20),
            width: 1920,
            height: 1080,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 35));

        expect(
          await prefs.playbackPosition(AppMode.demo, 45745),
          const Duration(minutes: 4),
        );

        // Advance past 95% (19m 30s / 20m = 97.5%) -> clears saved position.
        engine.report(
          const PlaybackStatus(
            playing: true,
            position: Duration(minutes: 19, seconds: 30),
            duration: Duration(minutes: 20),
            width: 1920,
            height: 1080,
          ),
        );
        await bloc.close();

        expect(await prefs.playbackPosition(AppMode.demo, 45745), isNull);
      },
    );
  });

  group('QualitySelectorSheet bitrate presets, keyboard shortcuts & PiP/VR', () {
    testWidgets(
      'QualitySelectorSheet renders bitrate presets and reports selected cap',
      (tester) async {
        int? picked = -1;
        await tester.pumpWidget(
          inApp(
            QualitySelectorSheet(
              sources: const [_streamSource],
              onSourceSelected: (_) {},
              showBitrateCaps: true,
              selectedMaxBitrate: null,
              onMaxBitrateSelected: (v) => picked = v,
            ),
          ),
        );

        expect(find.text('Auto'), findsOneWidget);
        expect(find.text('1080p (8 Mbps)'), findsOneWidget);
        expect(find.text('720p (4 Mbps)'), findsOneWidget);
        expect(find.text('480p (1.5 Mbps)'), findsOneWidget);

        await tester.tap(find.text('720p (4 Mbps)'));
        await tester.pumpAndSettle();
        expect(picked, 4000000);
      },
    );

    testWidgets(
      'F toggles fullscreen, M toggles mute, C opens subtitles sheet, and ↑/↓ adjust volume',
      (tester) async {
        useViewSize(tester, const Size(1280, 720));
        var filled = false;
        var muted = false;
        final volumeDeltas = <double>[];
        await tester.pumpWidget(
          inApp(
            PlayerOverlay(
              data: const PlayerOverlayData(
                status: samplePlayback,
                fillsScreen: false,
                movieTitle: 'Sintel',
                tracks: PlayerTracks(
                  subtitles: [MediaTrack(id: 'sub-1', title: 'English')],
                ),
              ),
              commands: CallbackPlayerCommands(
                onFillsScreen: (v) => filled = v,
                onToggleMute: () => muted = !muted,
                onAdjustVolume: volumeDeltas.add,
              ),
            ),
          ),
        );
        await waitForControls(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
        await tester.pump();
        expect(filled, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
        await tester.pump();
        expect(muted, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
        expect(volumeDeltas, [10.0, -10.0]);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
        await tester.pumpAndSettle();
        expect(find.text('Subtitles'), findsOneWidget);
        expect(find.text('Off'), findsOneWidget);
      },
    );

    testWidgets(
      'PlayerTopControls shows PiP when supported, hides on iOS by default, and renders VR icon/label',
      (tester) async {
        usePhoneView(tester, landscape: true);
        var pipToggled = false;

        // Default on iOS: PiP hidden, VR button uses Icons.view_in_ar + 'VR'.
        await tester.pumpWidget(
          inApp(
            PlayerTopControls(
              title: 'Sintel',
              fillsScreen: false,
              commands: CallbackPlayerCommands(
                onEnterPip: () => pipToggled = true,
              ),
            ),
          ),
        );
        expect(playerButton('Picture in picture'), findsNothing);
        expect(playerButton('VR'), findsOneWidget);
        expect(find.byIcon(Icons.view_in_ar), findsOneWidget);

        // When feature-detected PiP is enabled, PiP button renders and triggers callback.
        await tester.pumpWidget(
          inApp(
            PlayerTopControls(
              title: 'Sintel',
              fillsScreen: false,
              showPipOverride: true,
              commands: CallbackPlayerCommands(
                onEnterPip: () => pipToggled = true,
              ),
            ),
          ),
        );
        expect(playerButton('Picture in picture'), findsOneWidget);
        await tester.tap(playerButton('Picture in picture'));
        expect(pipToggled, isTrue);
      },
      variant: const TargetPlatformVariant({TargetPlatform.iOS}),
    );
  });
}
