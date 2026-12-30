import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/core/router/route_args.dart';
import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_bloc.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_event.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_state.dart';
import 'package:filmbuster/presentation/features/player/models/playback_status.dart';
import 'package:filmbuster/presentation/features/player/models/player_notice.dart';
import 'package:filmbuster/presentation/features/player/models/player_timings.dart';
import 'package:filmbuster/presentation/features/player/models/player_tracks.dart';
import 'package:filmbuster/presentation/features/player/models/seek_steps.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fake_playback_engine.dart';

const _source = PlayerSource(
  url: 'https://example.org/sintel-1080.mp4',
  label: '1080p',
);
const _otherSource = PlayerSource(
  url: 'https://example.org/sintel-720.mp4',
  label: '720p',
);

const _timings = PlayerTimings(
  firstFrame: Duration(milliseconds: 100),
  qualitySwitch: Duration(milliseconds: 100),
  stall: Duration(milliseconds: 100),
  seekCommitDelay: Duration(milliseconds: 20),
  engineCommand: Duration(milliseconds: 50),
  disposeGrace: Duration.zero,
  seekBudget: Duration(milliseconds: 30),
  reopenBudget: Duration(milliseconds: 30),
  recreateBudget: Duration(milliseconds: 30),
);

final _silentSourceTimeout =
    _timings.firstFrame * (_timings.maxSilentStarts + 1);

/// Longer than any chain of engine timeouts in [_timings].
const _allTimeoutsRunOut = Duration(seconds: 1);

const _playing = PlaybackStatus(
  position: Duration(seconds: 30),
  duration: Duration(minutes: 15),
  playing: true,
);

class _Session {
  _Session(this.tester, {this.resumeAt}) {
    bloc.stream.listen(states.add);
    addTearDown(bloc.close);
  }

  final WidgetTester tester;
  final Duration? resumeAt;
  final FakePlaybackEngine engine = FakePlaybackEngine();
  final List<PlayerState> states = [];

  late final PlayerBloc bloc = PlayerBloc(
    args: PlayerRouteArgs(
      source: _source,
      sources: const [_source, _otherSource],
      initialPosition: resumeAt,
    ),
    engine: engine,
    timings: _timings,
  );

  PlayerState get state => bloc.state;

  Future<void> elapse([Duration duration = Duration.zero]) =>
      tester.pump(duration);

  Future<void> startPlaying() async {
    bloc.add(const PlayerStarted());
    await elapse();
    engine.report(_playing);
    await elapse();
  }

  Future<void> send(PlayerEvent event) async {
    bloc.add(event);
    await elapse();
  }

  /// The engine plays on from [position], which proves that a stream flows.
  Future<void> playOnFrom(Duration position) async {
    engine.report(
      _playing.copyWith(position: position + const Duration(seconds: 2)),
    );
    await elapse();
    await elapse();
  }

  /// The engine forgets the position and the length of the stream it had, as
  /// it does while it opens another one.
  Future<void> reportOpening() async {
    engine.report(const PlaybackStatus(playing: true, buffering: true));
    await elapse();
  }
}

/// Runs [body] on the test clock against a fresh [_Session], then runs out
/// the timeouts left behind: a widget test would report them as pending, and
/// a bloc still waiting for one never closes.
void _sessionTest(
  String description,
  Future<void> Function(_Session session) body, {
  Duration? resumeAt,
}) {
  testWidgets(description, (tester) async {
    final session = _Session(tester, resumeAt: resumeAt);
    try {
      await body(session);
    } finally {
      await session.elapse(_allTimeoutsRunOut);
    }
  });
}

void main() {
  group('loading', () {
    _sessionTest('opens the source and plays once the engine shows progress', (
      session,
    ) async {
      final engine = session.engine;

      await session.startPlaying();

      expect(engine.callsOf('open'), ['open ${_source.url} ${Duration.zero}']);
      expect(session.state.loading, isFalse);
      expect(session.state.failure, isNull);
      expect(session.state.currentSource, _source);
    });

    _sessionTest(
      'stays loading while initial buffering is active and finishes once clear',
      (session) async {
        await session.send(const PlayerStarted());

        session.engine.report(
          const PlaybackStatus(
            position: Duration(seconds: 1),
            buffer: Duration(milliseconds: 1500),
            duration: Duration(minutes: 15),
            playing: true,
            buffering: true,
          ),
        );
        await session.elapse();

        expect(session.state.loading, isTrue);
        expect(session.state.loadingProgress, greaterThanOrEqualTo(0.90));

        session.engine.report(
          const PlaybackStatus(
            position: Duration(seconds: 1),
            buffer: Duration(seconds: 4),
            duration: Duration(minutes: 15),
            playing: true,
            buffering: false,
          ),
        );
        await session.elapse();

        expect(session.state.loading, isFalse);
        expect(session.state.loadingStage, PlayerLoadingStage.ready);
        expect(session.state.loadingProgress, 1.0);
      },
    );

    const leftAt = Duration(minutes: 20);
    _sessionTest('a stall before the first frame keeps the place to resume '
        'from', (session) async {
      await session.send(const PlayerStarted());
      await session.reportOpening();
      expect(session.state.playback?.position, leftAt);

      await session.send(const PlayerStallRecoveryRequested());

      expect(session.engine.callsOf('open'), [
        'open ${_source.url} $leftAt',
        'open ${_source.url} $leftAt',
      ]);
      await session.playOnFrom(leftAt);
    }, resumeAt: leftAt);

    _sessionTest('rebuilds a silent engine, then reports the source as dead', (
      session,
    ) async {
      final engine = session.engine;

      await session.send(const PlayerStarted());
      await session.elapse(_silentSourceTimeout);

      expect(engine.callsOf('recreateAt'), hasLength(_timings.maxSilentStarts));
      expect(session.state.loading, isFalse);
      expect(
        session.state.failure,
        const PlaybackFailure(PlaybackProblem.neverStarted),
      );
    });

    _sessionTest(
      'an engine rebuild that never finishes still ends in an error',
      (session) async {
        final engine = session.engine
          ..hangNext('recreateAt', times: _timings.maxSilentStarts);

        final worstCase =
            _silentSourceTimeout +
            _timings.engineCommand * _timings.maxSilentStarts;

        await session.send(const PlayerStarted());
        await session.elapse(worstCase);

        expect(
          engine.callsOf('recreateAt'),
          hasLength(_timings.maxSilentStarts),
        );
        expect(
          session.state.failure,
          const PlaybackFailure(PlaybackProblem.neverStarted),
        );
      },
    );

    _sessionTest('retry after a failure loads the source again', (
      session,
    ) async {
      final engine = session.engine;
      await session.send(const PlayerStarted());
      await session.elapse(_silentSourceTimeout);
      final opensBefore = engine.callsOf('open').length;

      await session.send(const PlayerRetryRequested());

      expect(session.state.loading, isTrue);
      expect(session.state.failure, isNull);
      expect(engine.callsOf('open'), hasLength(opensBefore + 1));
    });

    _sessionTest('retry after a silent source rebuilds the engine again', (
      session,
    ) async {
      final engine = session.engine;
      await session.send(const PlayerStarted());
      await session.elapse(_silentSourceTimeout);
      final recreatesBefore = engine.callsOf('recreateAt').length;

      await session.send(const PlayerRetryRequested());
      await session.elapse(_silentSourceTimeout);

      expect(
        engine.callsOf('recreateAt').length - recreatesBefore,
        _timings.maxSilentStarts,
      );
      expect(
        session.state.failure,
        const PlaybackFailure(PlaybackProblem.neverStarted),
      );
    });
  });

  group('commands', () {
    _sessionTest('play/pause pauses a playing engine', (session) async {
      await session.startPlaying();

      await session.send(const PlayerPlayPauseToggled());

      expect(session.engine.calls.last, 'pause');
    });

    _sessionTest('play/pause plays a paused engine', (session) async {
      await session.startPlaying();
      session.engine.report(_playing.copyWith(playing: false));

      await session.send(const PlayerPlayPauseToggled());

      expect(session.engine.calls.last, 'play');
    });

    _sessionTest('track choices reach the engine', (session) async {
      await session.startPlaying();

      await session.send(const PlayerAudioTrackSelected('2'));
      await session.send(const PlayerSubtitleTrackSelected('3'));
      await session.send(const PlayerSubtitleTrackSelected(null));

      expect(session.engine.calls.sublist(session.engine.calls.length - 3), [
        'selectAudioTrack 2',
        'selectSubtitleTrack 3',
        'selectSubtitleTrack null',
      ]);
    });

    _sessionTest('the tracks the engine reports reach the state', (
      session,
    ) async {
      await session.startPlaying();
      const tracks = PlayerTracks(
        audio: [MediaTrack(id: '1', language: 'en')],
        audioId: '1',
      );

      session.engine.reportTracks(tracks);
      await session.elapse();

      expect(session.state.tracks, tracks);
    });

    _sessionTest('a command the engine never answers rebuilds the stream and '
        'leaves the player responsive', (session) async {
      final engine = session.engine;
      await session.startPlaying();
      engine.hangNext('pause');

      await session.send(const PlayerPlayPauseToggled());
      await session.elapse(_timings.engineCommand);

      expect(
        session.states.map((state) => state.notice),
        contains(PlayerNotice.playerStuck),
      );
      expect(engine.callsOf('open').last, startsWith('open ${_source.url}'));

      await session.send(const PlayerSeekRequested(Duration(minutes: 2)));
      expect(session.state.pendingSeekTarget, const Duration(minutes: 2));
    });

    _sessionTest('a command the engine rejects leaves the stream alone', (
      session,
    ) async {
      final engine = session.engine;
      await session.startPlaying();
      final opensBefore = engine.callsOf('open').length;
      engine.failNext('selectSubtitleTrack');

      await session.send(const PlayerSubtitleTrackSelected('3'));
      await session.elapse(_timings.engineCommand);

      expect(session.state.notice, isNull);
      expect(engine.callsOf('open'), hasLength(opensBefore));
    });

    _sessionTest('the viewer switches between filling and fitting the screen', (
      session,
    ) async {
      await session.startPlaying();

      await session.send(const PlayerFillScreenChanged(true));
      expect(session.state.fillsScreen, isTrue);

      await session.send(const PlayerFillScreenChanged(false));
      expect(session.state.fillsScreen, isFalse);
    });
  });

  group('recovery', () {
    Future<void> recoverStalledStream(_Session session) async {
      await session.send(const PlayerStallRecoveryRequested());
      session.engine.report(
        _playing.copyWith(
          position: _playing.position + const Duration(seconds: 2),
        ),
      );
      await session.elapse();
      await session.elapse();
    }

    _sessionTest('buffering that outlasts the stall timeout reopens the '
        'stream where it stopped', (session) async {
      final engine = session.engine;
      await session.startPlaying();

      engine.report(_playing.copyWith(buffering: true));
      await session.elapse(_timings.stall);
      await session.elapse();

      expect(engine.callsOf('open'), [
        'open ${_source.url} ${Duration.zero}',
        'open ${_source.url} ${_playing.position}',
      ]);
    });

    _sessionTest('buffering that ends in time leaves the stream alone', (
      session,
    ) async {
      final engine = session.engine;
      await session.startPlaying();

      engine.report(_playing.copyWith(buffering: true));
      await session.elapse(_timings.stall ~/ 2);
      engine.report(_playing);
      await session.elapse(_timings.stall);

      expect(engine.callsOf('open'), hasLength(1));
    });

    _sessionTest(
      'a stall timer that fires during a seek leaves the seek alone',
      (session) async {
        final engine = session.engine;
        await session.startPlaying();
        engine.report(_playing.copyWith(buffering: true));
        await session.elapse(_timings.stall - const Duration(milliseconds: 10));

        await session.send(const PlayerSeekRequested(Duration(minutes: 5)));
        await session.elapse(const Duration(milliseconds: 15));
        expect(session.state.isSeekBuffering, isTrue);
        engine.report(_playing.copyWith(position: const Duration(minutes: 5)));
        await session.elapse();

        expect(engine.callsOf('seek'), ['seek 0:05:00.000000']);
        expect(engine.callsOf('open'), hasLength(1));
      },
    );

    _sessionTest('a stream reopened after the viewer paused stays paused', (
      session,
    ) async {
      await session.startPlaying();
      await session.send(const PlayerPlayPauseToggled());

      await recoverStalledStream(session);

      expect(session.engine.calls.last, 'pause');
      expect(session.state.isSeekBuffering, isFalse);
    });

    _sessionTest('a stream reopened while playing keeps playing', (
      session,
    ) async {
      await session.startPlaying();

      await recoverStalledStream(session);

      expect(session.engine.callsOf('pause'), isEmpty);
    });

    group('that fails', () {
      final reached = _playing.position;

      /// Playback stalls, and neither the reopened stream nor the rebuilt
      /// engine gets any further than opening it.
      Future<void> failRecovery(_Session session, {bool playing = true}) async {
        session.engine.report(
          _playing.copyWith(playing: playing, buffering: true),
        );
        await session.elapse(_timings.stall);
        await session.reportOpening();
        await session.elapse(_timings.reopenBudget);
        await session.reportOpening();
        await session.elapse(_timings.recreateBudget);
        await session.elapse();
        expect(session.state.notice, PlayerNotice.sourceStopped);
      }

      _sessionTest('is tried again from the same position until playback '
          'resumes', (session) async {
        final engine = session.engine;
        await session.startPlaying();
        await failRecovery(session);
        await session.reportOpening();
        expect(session.state.playback?.position, reached);
        final opens = engine.callsOf('open').length;

        await session.elapse(_timings.stall);
        await session.elapse();
        expect(engine.callsOf('open'), hasLength(opens + 1));
        expect(engine.callsOf('open').last, 'open ${_source.url} $reached');

        await session.playOnFrom(reached);
        expect(session.state.isBuffering, isFalse);
        expect(
          session.state.playback?.position,
          reached + const Duration(seconds: 2),
        );
      });

      _sessionTest('keeps the position for another quality', (session) async {
        await session.startPlaying();
        await failRecovery(session);

        await session.send(const PlayerQualitySwitchRequested(_otherSource));

        expect(
          session.engine.callsOf('open').last,
          'open ${_otherSource.url} $reached',
        );
      });

      _sessionTest('leaves the next skip to start from where playback was, '
          'not from a seek that never landed', (session) async {
        await session.startPlaying();
        await session.send(const PlayerSeekRequested(Duration(minutes: 5)));
        await session.elapse(_timings.seekBudget);
        await session.elapse(_timings.reopenBudget);
        await session.reportOpening();
        await session.elapse(_timings.recreateBudget);
        await session.elapse();
        expect(session.state.notice, PlayerNotice.sourceStopped);

        await session.send(const PlayerRelativeSeekRequested(10));

        expect(
          session.state.pendingSeekTarget,
          reached + const Duration(seconds: 10),
        );
      });

      _sessionTest('leaves a paused film paused', (session) async {
        await session.startPlaying();
        await session.send(const PlayerPlayPauseToggled());

        await failRecovery(session, playing: false);

        expect(session.engine.calls.last, 'pause');
      });
    });

    _sessionTest('a seek made during a recovery that fails is dropped', (
      session,
    ) async {
      await session.startPlaying();
      await session.send(const PlayerStallRecoveryRequested());

      await session.send(const PlayerSeekRequested(Duration(minutes: 5)));
      await session.elapse(_allTimeoutsRunOut);

      expect(session.state.notice, PlayerNotice.sourceStopped);
      expect(session.state.pendingSeekTarget, isNull);
    });

    _sessionTest(
      'a quality switch that never starts keeps the source and tells '
      'the viewer',
      (session) async {
        await session.startPlaying();

        await session.send(const PlayerQualitySwitchRequested(_otherSource));
        await session.elapse(_timings.qualitySwitch);
        await session.playOnFrom(_playing.position);

        expect(session.state.isSwitchingQuality, isFalse);
        expect(session.state.currentSource, _source);
        expect(session.state.notice, PlayerNotice.previousQualityKept);
      },
    );

    _sessionTest('a quality switch completes once the new source plays on', (
      session,
    ) async {
      final engine = session.engine;
      await session.startPlaying();

      await session.send(const PlayerQualitySwitchRequested(_otherSource));
      engine.report(
        _playing.copyWith(
          position: _playing.position + const Duration(seconds: 2),
        ),
      );
      await session.elapse();

      expect(
        engine.callsOf('open').last,
        'open ${_otherSource.url} ${_playing.position}',
      );
      expect(session.state.isSwitchingQuality, isFalse);
      expect(session.state.currentSource, _otherSource);
      expect(session.state.notice, isNull);
    });

    group('a quality switch made on pause', () {
      Future<void> pauseAndSwitch(_Session session) async {
        await session.startPlaying();
        await session.send(const PlayerPlayPauseToggled());
        session.engine.report(_playing.copyWith(playing: false));
        await session.elapse();
        await session.send(const PlayerQualitySwitchRequested(_otherSource));
      }

      /// The engine plays the source it has just opened.
      Future<void> playOn(_Session session) async {
        session.engine.report(
          _playing.copyWith(
            position: _playing.position + const Duration(seconds: 2),
          ),
        );
        await session.elapse();
      }

      void expectPausedWhereItWas(_Session session) {
        expect(session.engine.calls.sublist(session.engine.calls.length - 2), [
          'pause',
          'seek ${_playing.position}',
        ]);
        expect(session.state.playback?.playing, isFalse);
        expect(session.state.isSwitchingQuality, isFalse);
      }

      _sessionTest('stays paused where it was', (session) async {
        await pauseAndSwitch(session);

        await playOn(session);

        expect(
          session.engine.callsOf('open').last,
          'open ${_otherSource.url} ${_playing.position}',
        );
        expect(session.state.currentSource, _otherSource);
        expectPausedWhereItWas(session);
      });

      _sessionTest('goes back to the old source, still paused, when the other '
          'one does not start', (session) async {
        await pauseAndSwitch(session);

        await session.elapse(_timings.qualitySwitch);
        await playOn(session);

        expect(
          session.engine.callsOf('open').last,
          'open ${_source.url} ${_playing.position}',
        );
        expect(session.state.currentSource, _source);
        expect(session.state.notice, PlayerNotice.previousQualityKept);
        expectPausedWhereItWas(session);
      });

      _sessionTest('plays once the viewer presses play while it settles', (
        session,
      ) async {
        await pauseAndSwitch(session);
        session.engine.hangNext('pause');
        await playOn(session);

        await session.send(const PlayerPlayPauseToggled());
        await session.elapse(_timings.engineCommand);

        expect(session.engine.calls.last, 'play');
        expect(session.state.playback?.playing, isTrue);
      });

      _sessionTest('shows a paused film while the other source starts', (
        session,
      ) async {
        await pauseAndSwitch(session);

        session.engine.report(_playing);
        await session.elapse();

        expect(session.state.isSwitchingQuality, isTrue);
        expect(session.state.playback?.playing, isFalse);
        expect(session.state.pendingSeekTarget, _playing.position);
      });
    });
  });

  group('a quality switch', () {
    const target = Duration(minutes: 5);
    String opened(PlayerSource source, Duration at) => 'open ${source.url} $at';

    _sessionTest('after which the stream stalls is followed by a recovery', (
      session,
    ) async {
      final engine = session.engine;
      await session.startPlaying();
      await session.send(const PlayerQualitySwitchRequested(_otherSource));
      await session.playOnFrom(_playing.position);
      final position = engine.status.position;

      engine.report(engine.status.copyWith(buffering: true));
      await session.elapse(_timings.stall);
      await session.elapse();

      expect(engine.callsOf('open').last, opened(_otherSource, position));
      expect(session.state.waiting, PlayerWait.network);
    });

    _sessionTest('during which the stream stalls for good is followed by a '
        'recovery', (session) async {
      final engine = session.engine;
      await session.startPlaying();
      await session.send(const PlayerQualitySwitchRequested(_otherSource));

      engine.report(
        _playing.copyWith(
          position: _playing.position + const Duration(seconds: 2),
          buffering: true,
        ),
      );
      await session.elapse();
      expect(session.state.currentSource, _otherSource);
      await session.elapse(_timings.stall);
      await session.elapse();

      expect(session.state.isSeekBuffering, isTrue);
      expect(engine.callsOf('open'), hasLength(3));
    });

    _sessionTest('that leaves neither source playing recovers the old one '
        'without claiming that it plays', (session) async {
      final engine = session.engine;
      await session.startPlaying();
      await session.send(const PlayerQualitySwitchRequested(_otherSource));
      engine.report(_playing.copyWith(buffering: true));

      await session.elapse(_timings.qualitySwitch);
      await session.elapse(_timings.qualitySwitch);

      expect(session.state.isSwitchingQuality, isFalse);
      expect(session.state.isSeekBuffering, isTrue);
      expect(session.state.notice, isNull);
      expect(engine.callsOf('open').skip(1), [
        opened(_otherSource, _playing.position),
        opened(_source, _playing.position),
        opened(_source, _playing.position),
      ]);

      await session.elapse(_allTimeoutsRunOut);
      expect(session.state.notice, PlayerNotice.sourceStopped);
      expect(session.state.isBuffering, isFalse);
    });

    _sessionTest('on pause that needs a recovery leaves the film paused', (
      session,
    ) async {
      await session.startPlaying();
      await session.send(const PlayerPlayPauseToggled());
      session.engine.report(_playing.copyWith(playing: false));
      await session.send(const PlayerQualitySwitchRequested(_otherSource));
      await session.elapse(_timings.qualitySwitch);
      await session.elapse(_timings.qualitySwitch);
      expect(session.state.isSeekBuffering, isTrue);

      await session.reportOpening();
      await session.playOnFrom(_playing.position);

      expect(session.state.isSeekBuffering, isFalse);
      expect(session.engine.calls.last, 'pause');
    });

    _sessionTest('during a stall recovery keeps the position and takes over', (
      session,
    ) async {
      final engine = session.engine;
      await session.startPlaying();
      await session.send(const PlayerStallRecoveryRequested());
      await session.reportOpening();

      await session.send(const PlayerQualitySwitchRequested(_otherSource));

      expect(
        engine.callsOf('open').last,
        opened(_otherSource, _playing.position),
      );
      expect(session.state.pendingSeekTarget, _playing.position);
      expect(session.state.waiting, isNull);

      await session.playOnFrom(_playing.position);
      final calls = [...engine.calls];
      await session.elapse(_allTimeoutsRunOut);
      expect(engine.calls, calls);
      expect(session.state.currentSource, _otherSource);
      expect(session.state.notice, isNull);
    });

    _sessionTest('during a seek that reopened the stream starts at its target '
        'and takes over', (session) async {
      final engine = session.engine;
      await session.startPlaying();
      await session.send(const PlayerSeekRequested(target));
      await session.elapse(_timings.seekBudget);
      await session.reportOpening();

      await session.send(const PlayerQualitySwitchRequested(_otherSource));

      expect(engine.callsOf('open').last, opened(_otherSource, target));
      expect(session.state.pendingSeekTarget, target);

      await session.playOnFrom(target);
      final calls = [...engine.calls];
      await session.elapse(_allTimeoutsRunOut);
      expect(engine.calls, calls);
      expect(session.state.pendingSeekTarget, isNull);
    });

    _sessionTest('right after a skip starts where the skip leads', (
      session,
    ) async {
      final engine = session.engine;
      await session.startPlaying();
      await session.send(const PlayerRelativeSeekRequested(30));

      await session.send(const PlayerQualitySwitchRequested(_otherSource));
      await session.elapse(_timings.seekCommitDelay);

      expect(
        engine.callsOf('open').last,
        opened(_otherSource, const Duration(minutes: 1)),
      );
      expect(engine.callsOf('seek'), isEmpty);
    });

    _sessionTest('is not over while the previous stream still reports', (
      session,
    ) async {
      await session.startPlaying();
      await session.send(const PlayerSeekRequested(Duration(seconds: 10)));
      await session.send(const PlayerQualitySwitchRequested(_otherSource));

      session.engine.report(_playing);
      await session.elapse();

      expect(session.state.isSwitchingQuality, isTrue);
    });

    group('with a seek made meanwhile', () {
      Future<void> switchAndSeek(_Session session) async {
        await session.startPlaying();
        await session.send(const PlayerQualitySwitchRequested(_otherSource));
        await session.reportOpening();
        await session.send(const PlayerSeekRequested(target));
      }

      _sessionTest('goes there once the new source plays', (session) async {
        await switchAndSeek(session);
        expect(session.state.pendingSeekTarget, target);
        expect(session.engine.callsOf('seek'), isEmpty);

        await session.playOnFrom(_playing.position);
        expect(session.engine.callsOf('seek'), ['seek $target']);
        await session.playOnFrom(target);

        expect(session.state.currentSource, _otherSource);
        expect(session.state.isBuffering, isFalse);
        expect(session.state.pendingSeekTarget, isNull);
      });

      _sessionTest('returns to the old source there', (session) async {
        await switchAndSeek(session);

        await session.elapse(_timings.qualitySwitch);
        await session.playOnFrom(target);

        expect(session.engine.callsOf('open').last, opened(_source, target));
        expect(session.engine.callsOf('seek'), isEmpty);
        expect(session.state.notice, PlayerNotice.previousQualityKept);
      });

      _sessionTest('adds up skips and keeps them within the film', (
        session,
      ) async {
        await session.startPlaying();
        await session.send(const PlayerQualitySwitchRequested(_otherSource));
        await session.reportOpening();

        await session.send(const PlayerRelativeSeekRequested(10));
        await session.send(const PlayerRelativeSeekRequested(10));
        expect(session.state.pendingSeekTarget, const Duration(seconds: 50));

        await session.send(const PlayerSeekRequested(Duration(hours: 1)));
        expect(session.state.pendingSeekTarget, _playing.duration);
      });
    });
  });

  _sessionTest('the film keeps its length while its stream is opened anew', (
    session,
  ) async {
    await session.startPlaying();
    await session.send(const PlayerStallRecoveryRequested());

    await session.reportOpening();

    expect(session.state.playback?.duration, _playing.duration);
    expect(session.state.pendingSeekTarget, _playing.position);
  });

  group('fullscreen', () {
    _sessionTest('is entered and left on request', (session) async {
      await session.startPlaying();

      await session.send(const PlayerFullscreenToggled());
      expect(session.state.isFullscreen, isTrue);

      await session.send(const PlayerFullscreenToggled());
      expect(session.state.isFullscreen, isFalse);
      expect(session.engine.callsOf('setFullscreen'), [
        'setFullscreen true',
        'setFullscreen false',
      ]);
    });

    _sessionTest(
      'left without the player is entered again at the first press',
      (session) async {
        await session.startPlaying();
        await session.send(const PlayerFullscreenToggled());

        await session.send(const PlayerFullscreenChanged(false));
        expect(session.state.isFullscreen, isFalse);
        await session.send(const PlayerFullscreenToggled());

        expect(
          session.engine.callsOf('setFullscreen').last,
          'setFullscreen true',
        );
      },
    );

    for (final (description, events, calls) in const [
      (
        'closing gives back the fullscreen that the player took',
        [PlayerFullscreenToggled(), PlayerFullscreenChanged(true)],
        ['setFullscreen true', 'setFullscreen false'],
      ),
      (
        'closing leaves a window that was fullscreen before as it was',
        [PlayerFullscreenChanged(true)],
        <String>[],
      ),
    ]) {
      test(description, () async {
        final engine = FakePlaybackEngine();
        final bloc = PlayerBloc(
          args: const PlayerRouteArgs(source: _source),
          engine: engine,
          timings: _timings,
        )..add(const PlayerStarted());
        events.forEach(bloc.add);
        await pumpEventQueue();

        await bloc.close();

        expect(engine.callsOf('setFullscreen'), calls);
      });
    }
  });

  group('progress', () {
    _sessionTest('a burst of skips seeks once, to their sum', (session) async {
      await session.startPlaying();

      for (var i = 0; i < 3; i++) {
        await session.send(const PlayerRelativeSeekRequested(10));
      }
      expect(session.state.pendingSeekTarget, const Duration(minutes: 1));
      await session.elapse(_timings.seekCommitDelay);
      session.engine.report(
        _playing.copyWith(position: const Duration(minutes: 1)),
      );
      await session.elapse();

      expect(session.engine.callsOf('seek'), ['seek 0:01:00.000000']);
      expect(session.engine.callsOf('open'), hasLength(1));
    });

    _sessionTest('a short skip during playback still seeks', (session) async {
      await session.startPlaying();

      await session.send(const PlayerRelativeSeekRequested(arrowSeekSeconds));
      session.engine.report(
        _playing.copyWith(
          position: _playing.position + const Duration(seconds: 1),
        ),
      );
      await session.elapse();
      await session.elapse(_timings.seekCommitDelay);

      expect(session.engine.callsOf('seek'), ['seek 0:00:32.000000']);
    });

    _sessionTest('a skip made while a seek is landing still seeks', (
      session,
    ) async {
      await session.startPlaying();
      await session.send(const PlayerRelativeSeekRequested(10));
      await session.elapse(_timings.seekCommitDelay);

      await session.send(const PlayerRelativeSeekRequested(10));
      session.engine.report(
        _playing.copyWith(position: const Duration(seconds: 40)),
      );
      await session.elapse();
      await session.elapse(_timings.seekCommitDelay);

      expect(session.engine.callsOf('seek'), [
        'seek 0:00:40.000000',
        'seek 0:00:50.000000',
      ]);
    });

    _sessionTest('position ticks reach the state at most every progress step', (
      session,
    ) async {
      await session.startPlaying();
      session.states.clear();

      for (var tick = 1; tick <= 20; tick++) {
        session.engine.report(
          _playing.copyWith(
            position: _playing.position + Duration(milliseconds: 50 * tick),
          ),
        );
        await session.elapse();
      }

      final published = session.states.map((state) => state.playback).toSet();
      expect(published.length, lessThanOrEqualTo(6));
    });

    _sessionTest('a pause reaches the state without waiting for a step', (
      session,
    ) async {
      await session.startPlaying();

      session.engine.report(
        _playing.copyWith(
          position: _playing.position + const Duration(milliseconds: 10),
          playing: false,
        ),
      );
      await session.elapse();

      expect(session.state.playback?.playing, isFalse);
    });

    _sessionTest('a pending seek clears on the first tick at its target', (
      session,
    ) async {
      await session.startPlaying();
      const target = Duration(minutes: 5);
      await session.send(const PlayerSeekRequested(target));
      expect(session.state.pendingSeekTarget, target);

      session.engine.report(_playing.copyWith(position: target));
      await session.elapse();

      expect(session.state.pendingSeekTarget, isNull);
    });
  });

  test(
    'closing pauses the engine and disposes it after the grace period',
    () async {
      final engine = FakePlaybackEngine();
      const grace = Duration(milliseconds: 50);
      final bloc = PlayerBloc(
        args: const PlayerRouteArgs(source: _source),
        engine: engine,
        timings: const PlayerTimings(disposeGrace: grace),
      );
      bloc.add(const PlayerStarted());
      await pumpEventQueue();

      await bloc.close();

      expect(engine.callsOf('pause'), hasLength(1));
      expect(engine.callsOf('dispose'), isEmpty);
      await Future<void>.delayed(grace);
      expect(engine.callsOf('dispose'), hasLength(1));
    },
  );
}
