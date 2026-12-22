import 'dart:async';

import 'package:filmbuster/core/router/route_args.dart';
import 'package:filmbuster/domain/models/playback_session.dart';
import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_bloc.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_event.dart';
import 'package:filmbuster/presentation/features/player/models/playback_status.dart';
import 'package:filmbuster/presentation/features/player/models/player_notice.dart';
import 'package:filmbuster/presentation/features/player/models/player_timings.dart';
import 'package:filmbuster/presentation/features/player/models/player_tracks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../support/fake_playback_engine.dart';

class _MockCinemaRepository extends Mock implements CinemaRepository {}

const _library = PlayerSource(
  url: 'https://media.home.arpa/api/v1/stream/src-1',
  label: 'Library',
);
const _direct = PlayerSource(
  url: 'https://cdn.example.com/sintel.mp4',
  label: '720p',
);

const _timings = PlayerTimings(
  qualitySwitch: Duration(milliseconds: 100),
  engineCommand: Duration(milliseconds: 50),
  disposeGrace: Duration.zero,
  progressStep: Duration.zero,
  seekBudget: Duration(milliseconds: 30),
  reopenBudget: Duration(milliseconds: 30),
  recreateBudget: Duration(milliseconds: 30),
);

/// Longer than any chain of engine timeouts in [_timings].
const _allTimeoutsRunOut = Duration(seconds: 1);

const _resumedAt = Duration(hours: 1);
const _filmLength = Duration(hours: 2);

String _playlist(int session) =>
    'https://media.home.arpa/api/v1/playback/pb-$session/master.m3u8';

/// A film resumed at an hour from a server playlist that begins there. The
/// server numbers its sessions from 1.
class _HlsPlayback {
  _HlsPlayback(this.tester) {
    when(() => cinema.deletePlaybackSession(any())).thenAnswer((_) async {});
    when(
      () => cinema.createPlaybackSession(
        sourceId: 'src-1',
        profile: any(named: 'profile'),
        startAt: any(named: 'startAt'),
        audioTrackId: any(named: 'audioTrackId'),
        maxBitrate: any(named: 'maxBitrate'),
      ),
    ).thenAnswer((call) async {
      requestedStarts.add(call.namedArguments[#startAt] as double?);
      final session = _session(requestedStarts.length);
      await serverDelay?.future;
      return session;
    });
    addTearDown(bloc.close);
  }

  final WidgetTester tester;
  final _MockCinemaRepository cinema = _MockCinemaRepository();
  final FakePlaybackEngine engine = FakePlaybackEngine();
  final List<double?> requestedStarts = [];

  /// Holds back the answers of the server until it completes.
  Completer<void>? serverDelay;

  late final PlayerBloc bloc = PlayerBloc(
    args: const PlayerRouteArgs(
      source: _library,
      sources: [_library, _direct],
      sourceId: 'src-1',
      isServerStream: true,
      initialPosition: _resumedAt,
    ),
    engine: engine,
    timings: _timings,
    cinemaRepository: cinema,
    profile: PlaybackProfile.webChromium,
  );

  static PlaybackSession _session(int number) => PlaybackSession(
    id: 'pb-$number',
    sourceId: 'src-1',
    mode: PlaybackMode.remux,
    delivery: SourceDelivery.hls,
    hlsUrl: Uri.parse(_playlist(number)),
    durationSeconds: _filmLength.inSeconds.toDouble(),
    expiresAt: DateTime.utc(2026, 12, 9),
    audioTracks: const [
      AudioTrackInfo(
        id: 'a0',
        label: 'English',
        lang: 'en',
        channels: 2,
        codec: 'aac',
      ),
    ],
  );

  Future<void> elapse([Duration duration = Duration.zero]) =>
      tester.pump(duration);

  Future<void> send(PlayerEvent event) async {
    bloc.add(event);
    await elapse();
  }

  /// The engine plays the playlist at [position] of its own time.
  Future<void> reportPlaylist(Duration position) => report(
    PlaybackStatus(
      position: position,
      duration: const Duration(minutes: 3),
      playing: true,
    ),
  );

  Future<void> report(PlaybackStatus status) async {
    engine.report(status);
    await elapse();
    await elapse();
  }

  /// Plays until a minute after the start of the playlist.
  Future<void> startPlaying() async {
    await send(const PlayerStarted());
    await elapse();
    await reportPlaylist(const Duration(minutes: 1));
  }

  String get lastOpened => engine.callsOf('open').last;
}

void _hlsTest(
  String description,
  Future<void> Function(_HlsPlayback playback) body,
) {
  testWidgets(description, (tester) async {
    final playback = _HlsPlayback(tester);
    try {
      await body(playback);
    } finally {
      await playback.elapse(_allTimeoutsRunOut);
    }
  });
}

void main() {
  setUpAll(() => registerFallbackValue(PlaybackProfile.webChromium));

  const switchedAt = Duration(hours: 1, minutes: 1);
  const directPlaying = PlaybackStatus(
    position: Duration(hours: 1, minutes: 1, seconds: 2),
    duration: _filmLength,
    playing: true,
  );

  _hlsTest('a skip made while a change of the bitrate opens its session is '
      'where that session starts', (playback) async {
    await playback.startPlaying();
    final serverDelay = playback.serverDelay = Completer();
    await playback.send(const PlayerBitrateCapSelected(4000000));

    await playback.send(const PlayerRelativeSeekRequested(30));
    await playback.elapse(_timings.seekCommitDelay);
    serverDelay.complete();
    await playback.elapse();
    await playback.elapse();

    expect(playback.requestedStarts.last, switchedAt.inSeconds + 30);
    expect(playback.engine.callsOf('seek'), isEmpty);
    expect(playback.lastOpened, 'open ${_playlist(3)} ${Duration.zero}');
    verify(() => playback.cinema.deletePlaybackSession('pb-2')).called(1);

    await playback.reportPlaylist(const Duration(seconds: 1));
    expect(
      playback.bloc.state.playback?.position,
      switchedAt + const Duration(seconds: 31),
    );
    expect(playback.bloc.state.isBuffering, isFalse);
  });

  group('while the playlist of a distant seek opens', () {
    const target = Duration(minutes: 100);
    const opening = PlaybackStatus(playing: true, buffering: true);

    Future<void> seekFarAway(_HlsPlayback playback) async {
      await playback.startPlaying();
      await playback.send(const PlayerSeekRequested(target));
      await playback.elapse();
      expect(playback.lastOpened, 'open ${_playlist(2)} ${Duration.zero}');
      await playback.report(opening);
    }

    _hlsTest('the film stands where the seek goes', (playback) async {
      await seekFarAway(playback);
      expect(playback.bloc.state.playback?.position, target);

      await playback.elapse(_timings.reopenBudget);
      expect(playback.bloc.state.playback?.position, target);

      await playback.send(const PlayerRelativeSeekRequested(10));
      expect(
        playback.bloc.state.pendingSeekTarget,
        target + const Duration(seconds: 10),
      );
      await playback.reportPlaylist(const Duration(seconds: 10));
    });

    _hlsTest('a stall is recovered from where the seek goes', (playback) async {
      await seekFarAway(playback);

      await playback.elapse(_timings.reopenBudget);
      await playback.elapse(_timings.stall);
      await playback.elapse();

      expect(playback.requestedStarts, [
        _resumedAt.inSeconds,
        target.inSeconds,
        target.inSeconds,
      ]);
      await playback.reportPlaylist(const Duration(seconds: 1));
    });

    _hlsTest('another seek within it takes over', (playback) async {
      await seekFarAway(playback);
      await playback.report(
        opening.copyWith(duration: const Duration(minutes: 3)),
      );

      await playback.send(
        PlayerSeekRequested(target + const Duration(seconds: 10)),
      );
      expect(playback.engine.callsOf('seek'), [
        'seek ${const Duration(seconds: 10)}',
      ]);
      await playback.reportPlaylist(const Duration(seconds: 11));
      await playback.elapse(_timings.reopenBudget);

      expect(playback.bloc.state.notice, isNull);
      expect(playback.bloc.state.isSeekBuffering, isFalse);
    });

    _hlsTest('another seek within it leaves a paused film paused', (
      playback,
    ) async {
      await playback.startPlaying();
      await playback.send(const PlayerPlayPauseToggled());
      await playback.report(
        const PlaybackStatus(
          position: Duration(minutes: 1),
          duration: Duration(minutes: 3),
        ),
      );
      await playback.send(const PlayerSeekRequested(target));
      await playback.elapse();
      await playback.report(
        opening.copyWith(duration: const Duration(minutes: 3)),
      );

      await playback.send(
        PlayerSeekRequested(target + const Duration(seconds: 3)),
      );
      await playback.reportPlaylist(const Duration(seconds: 4));
      await playback.elapse();

      expect(playback.engine.calls.last, 'pause');
      expect(playback.bloc.state.isSeekBuffering, isFalse);
    });

    _hlsTest('what the previous playlist still reports does not end the seek', (
      playback,
    ) async {
      await seekFarAway(playback);

      await playback.reportPlaylist(const Duration(minutes: 1, seconds: 1));
      expect(playback.bloc.state.isSeekBuffering, isTrue);

      await playback.reportPlaylist(const Duration(milliseconds: 200));
      expect(playback.bloc.state.isSeekBuffering, isFalse);
    });
  });

  group('while the server opens the session of a distant seek', () {
    const target = Duration(minutes: 100);

    Future<void> toggleMeanwhile(_HlsPlayback playback) async {
      final serverDelay = playback.serverDelay = Completer();
      await playback.send(const PlayerSeekRequested(target));
      await playback.send(const PlayerPlayPauseToggled());
      serverDelay.complete();
      await playback.elapse();
      await playback.elapse();
      expect(playback.lastOpened, 'open ${_playlist(2)} ${Duration.zero}');
      await playback.reportPlaylist(const Duration(seconds: 1));
      await playback.elapse();
      expect(playback.bloc.state.isSeekBuffering, isFalse);
    }

    _hlsTest('play resumes a paused film', (playback) async {
      await playback.startPlaying();
      await playback.send(const PlayerPlayPauseToggled());
      await playback.report(
        const PlaybackStatus(
          position: Duration(minutes: 1),
          duration: Duration(minutes: 3),
        ),
      );

      await toggleMeanwhile(playback);

      expect(playback.engine.callsOf('pause'), hasLength(1));
    });

    _hlsTest('pause stops a playing film', (playback) async {
      await playback.startPlaying();

      await toggleMeanwhile(playback);

      expect(playback.engine.calls.last, 'pause');
    });
  });

  _hlsTest('a film that stalls before its first frame still resumes where the '
      'viewer left it', (playback) async {
    await playback.send(const PlayerStarted());
    await playback.elapse();
    await playback.report(const PlaybackStatus(playing: true, buffering: true));

    await playback.elapse(_timings.stall);
    await playback.elapse();

    expect(playback.requestedStarts, [
      _resumedAt.inSeconds,
      _resumedAt.inSeconds,
    ]);
    await playback.reportPlaylist(const Duration(seconds: 1));
  });

  group('a switch away from a server playlist', () {
    _hlsTest('goes back to the same place of the playlist when the other '
        'source does not start', (playback) async {
      await playback.startPlaying();
      await playback.send(const PlayerQualitySwitchRequested(_direct));
      expect(playback.lastOpened, 'open ${_direct.url} $switchedAt');

      await playback.elapse(_timings.qualitySwitch);
      expect(
        playback.lastOpened,
        'open ${_playlist(1)} ${const Duration(minutes: 1)}',
      );
      await playback.reportPlaylist(const Duration(minutes: 1, seconds: 2));

      expect(playback.bloc.state.notice, PlayerNotice.previousQualityKept);
      expect(
        playback.bloc.state.playback?.position,
        switchedAt + const Duration(seconds: 2),
      );
      verifyNever(() => playback.cinema.deletePlaybackSession(any()));
    });

    _hlsTest('leaves the time of the playlist and its session behind', (
      playback,
    ) async {
      await playback.startPlaying();
      expect(playback.bloc.state.tracks.audio, hasLength(1));
      await playback.send(const PlayerQualitySwitchRequested(_direct));

      await playback.report(directPlaying);
      await playback.report(directPlaying.copyWith(buffer: _filmLength));

      final state = playback.bloc.state;
      expect(state.currentSource, _direct);
      expect(state.playback?.position, directPlaying.position);
      expect(state.playback?.duration, _filmLength);
      expect(state.tracks, PlayerTracks.empty);
      verify(() => playback.cinema.deletePlaybackSession('pb-1')).called(1);

      playback.engine.reportError('HTTP error 403 Forbidden');
      await playback.elapse();
      expect(playback.requestedStarts, hasLength(1));
    });

    _hlsTest('asks the server for a seek that the playlist does not reach', (
      playback,
    ) async {
      await playback.startPlaying();
      await playback.send(const PlayerQualitySwitchRequested(_direct));
      await playback.send(const PlayerSeekRequested(Duration(minutes: 30)));

      await playback.elapse(_timings.qualitySwitch);
      expect(
        playback.lastOpened,
        'open ${_playlist(1)} ${const Duration(minutes: 1)}',
      );
      await playback.reportPlaylist(const Duration(minutes: 1, seconds: 2));
      await playback.elapse();

      expect(playback.requestedStarts, [
        _resumedAt.inSeconds,
        const Duration(minutes: 30).inSeconds,
      ]);
      expect(playback.lastOpened, 'open ${_playlist(2)} ${Duration.zero}');
    });

    _hlsTest('drops the session that a distant seek had asked for', (
      playback,
    ) async {
      await playback.startPlaying();
      final serverDelay = playback.serverDelay = Completer();
      const target = Duration(minutes: 90);
      await playback.send(const PlayerSeekRequested(target));

      await playback.send(const PlayerQualitySwitchRequested(_direct));
      serverDelay.complete();
      await playback.elapse();

      expect(playback.engine.callsOf('open').skip(1), [
        'open ${_direct.url} $target',
      ]);
      verify(() => playback.cinema.deletePlaybackSession('pb-2')).called(1);
    });

    _hlsTest('goes on after it took over from a change of the bitrate', (
      playback,
    ) async {
      await playback.startPlaying();
      final serverDelay = playback.serverDelay = Completer();
      await playback.send(const PlayerBitrateCapSelected(4000000));

      await playback.send(const PlayerQualitySwitchRequested(_direct));
      serverDelay.complete();
      await playback.elapse();

      expect(playback.bloc.state.isSwitchingQuality, isTrue);
      expect(playback.lastOpened, 'open ${_direct.url} $switchedAt');
    });

    _hlsTest('is called off by choosing the source that was playing', (
      playback,
    ) async {
      await playback.startPlaying();
      await playback.send(const PlayerQualitySwitchRequested(_direct));

      await playback.send(const PlayerQualitySwitchRequested(_library));

      expect(
        playback.lastOpened,
        'open ${_playlist(1)} ${const Duration(minutes: 1)}',
      );
      await playback.reportPlaylist(const Duration(minutes: 1, seconds: 2));
      expect(playback.bloc.state.currentSource, _library);
      expect(playback.bloc.state.isSwitchingQuality, isFalse);
    });
  });
}
