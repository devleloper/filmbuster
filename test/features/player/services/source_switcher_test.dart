import 'dart:async';

import 'package:filmbuster/presentation/features/player/services/source_switcher.dart';
import 'package:flutter_test/flutter_test.dart';

const _fullHd = 'https://example.org/sintel-1080.mp4';
const _hd = 'https://example.org/sintel-720.mp4';
const _sd = 'https://example.org/sintel-480.mp4';

const _position = Duration(minutes: 4);

/// A switcher over a player that starts a source only when the test says so.
class _Player {
  late final SourceSwitcher switcher = SourceSwitcher(
    open: (url, position) {
      final start = position > reach ? reach : position;
      opened.add((url, start));
      return start;
    },
    playsOnPast: (position) {
      final start = Completer<bool>();
      _starts.add(start);
      return start.future;
    },
    pauseAt: (position) async => pausedAt.add(position),
  );

  /// How far into the film the sources can start.
  Duration reach = const Duration(hours: 1);

  final List<(String, Duration)> opened = [];
  final List<Duration> pausedAt = [];
  final List<Completer<bool>> _starts = [];

  Future<SwitchOutcome> switchTo(
    String url, {
    Duration position = _position,
    bool playing = true,
  }) => switcher.switchTo(
    url,
    workingUrl: _fullHd,
    position: position,
    playing: playing,
  );

  /// Reports whether the source opened as number [index] started playing.
  Future<void> answer(int index, {required bool started}) async {
    _starts[index].complete(started);
    await pumpEventQueue();
  }
}

void main() {
  late _Player player;

  setUp(() => player = _Player());

  test('a source that starts takes over at the same position', () async {
    final outcome = player.switchTo(_hd);
    expect(player.switcher.isBusy, isTrue);

    await player.answer(0, started: true);

    expect(await outcome, SwitchOutcome.switched);
    expect(player.opened, [(_hd, _position)]);
    expect(player.pausedAt, isEmpty);
    expect(player.switcher.isBusy, isFalse);
  });

  test('a source that does not start gives way to the working one at the '
      'same position', () async {
    final outcome = player.switchTo(_hd);

    await player.answer(0, started: false);
    expect(player.opened, [(_hd, _position), (_fullHd, _position)]);
    expect(player.switcher.isBusy, isTrue);
    await player.answer(1, started: true);

    expect(await outcome, SwitchOutcome.reverted);
    expect(player.switcher.isBusy, isFalse);
  });

  test('it fails when the working source does not come back either', () async {
    final outcome = player.switchTo(_hd, playing: false);

    await player.answer(0, started: false);
    await player.answer(1, started: false);

    expect(await outcome, SwitchOutcome.failed);
    expect(player.pausedAt, isEmpty);
    expect(player.switcher.isBusy, isFalse);
  });

  group('a seek during a switch', () {
    const target = Duration(minutes: 20);

    test('is left over when the source had started elsewhere', () async {
      final outcome = player.switchTo(_hd, playing: false);

      player.switcher.seekTo(target);
      await player.answer(0, started: true);

      expect(await outcome, SwitchOutcome.switched);
      expect(player.pausedAt, [_position]);
      expect(player.switcher.missedSeek, target);
    });

    test('is where the next source starts', () async {
      final outcome = player.switchTo(_hd);

      player.switcher.seekTo(target);
      await player.answer(0, started: false);
      await player.answer(1, started: true);

      expect(await outcome, SwitchOutcome.reverted);
      expect(player.opened.last, (_fullHd, target));
      expect(player.switcher.missedSeek, isNull);
    });
  });

  test(
    'a source that does not reach the position leaves a seek over',
    () async {
      player.reach = const Duration(minutes: 1);

      final outcome = player.switchTo(_hd);
      await player.answer(0, started: true);
      await outcome;

      expect(player.opened, [(_hd, player.reach)]);
      expect(player.switcher.missedSeek, _position);
    },
  );

  group('a later switch', () {
    test('takes over from one still starting', () async {
      final first = player.switchTo(_hd);
      final second = player.switchTo(_sd);

      await player.answer(0, started: true);
      expect(await first, SwitchOutcome.superseded);
      expect(player.switcher.isBusy, isTrue);

      await player.answer(1, started: true);
      expect(await second, SwitchOutcome.switched);
      expect(player.opened, [(_hd, _position), (_sd, _position)]);
    });

    test('is not undone when the earlier one fails', () async {
      final first = player.switchTo(_hd);
      final second = player.switchTo(_sd);

      await player.answer(0, started: false);
      expect(await first, SwitchOutcome.superseded);
      expect(player.opened, [(_hd, _position), (_sd, _position)]);

      await player.answer(1, started: true);
      expect(await second, SwitchOutcome.switched);
    });

    test('takes over from a return to the working source', () async {
      final first = player.switchTo(_hd);
      await player.answer(0, started: false);
      final second = player.switchTo(_sd);

      await player.answer(1, started: true);
      expect(await first, SwitchOutcome.superseded);

      await player.answer(2, started: true);
      expect(await second, SwitchOutcome.switched);
    });

    test('keeps the position and the pause taken before the first', () async {
      final first = player.switchTo(_hd, playing: false);
      // An engine that is opening a stream reports neither.
      final second = player.switchTo(_sd, position: Duration.zero);

      await player.answer(0, started: true);
      await player.answer(1, started: true);
      await Future.wait([first, second]);

      expect(player.opened.last, (_sd, _position));
      expect(player.pausedAt, [_position]);
    });
  });

  group('a paused film', () {
    test('stays paused at the same position on the new source', () async {
      final outcome = player.switchTo(_hd, playing: false);
      expect(player.switcher.playing, isFalse);

      await player.answer(0, started: true);

      expect(await outcome, SwitchOutcome.switched);
      expect(player.pausedAt, [_position]);
    });

    test('stays paused when the working source comes back', () async {
      final outcome = player.switchTo(_hd, playing: false);

      await player.answer(0, started: false);
      await player.answer(1, started: true);

      expect(await outcome, SwitchOutcome.reverted);
      expect(player.pausedAt, [_position]);
    });
  });

  group('play or pause during a switch', () {
    test('pauses a playing film once the source has started', () async {
      final outcome = player.switchTo(_hd);

      player.switcher.togglePlaying();
      expect(player.switcher.playing, isFalse);
      expect(player.pausedAt, isEmpty);
      await player.answer(0, started: true);

      await outcome;
      expect(player.pausedAt, [_position]);
    });

    test('lets a paused film play on', () async {
      final outcome = player.switchTo(_hd, playing: false);

      player.switcher.togglePlaying();
      await player.answer(0, started: true);

      await outcome;
      expect(player.pausedAt, isEmpty);
    });
  });
}
