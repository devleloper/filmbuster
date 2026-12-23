import 'dart:async';

enum SwitchOutcome {
  switched,

  /// The new source did not start, so the previous one plays again.
  reverted,

  /// Neither the new source nor the previous one started.
  failed,

  /// A later switch took over.
  superseded,
}

/// Moves playback to another source of the same film. The position and
/// whether the film plays are taken once, before the first of a run of
/// switches, because an engine that is opening a stream reports neither.
/// Until the switch ends the viewer changes them through [seekTo] and
/// [togglePlaying].
class SourceSwitcher {
  /// [open] returns the position the source starts at, which differs from the
  /// one asked for when the source does not reach that far.
  SourceSwitcher({
    required Duration Function(String url, Duration position) open,
    required Future<bool> Function(Duration position) playsOnPast,
    required Future<void> Function(Duration position) pauseAt,
  }) : _open = open,
       _playsOnPast = playsOnPast,
       _pauseAt = pauseAt;

  final Duration Function(String url, Duration position) _open;
  final Future<bool> Function(Duration position) _playsOnPast;
  final Future<void> Function(Duration position) _pauseAt;

  String? _workingUrl;
  Duration _position = Duration.zero;
  Duration _startedAt = Duration.zero;
  bool _playing = true;
  int _generation = 0;

  bool get isBusy => _workingUrl != null;

  /// Where the viewer wants to be when the open source starts elsewhere.
  Duration? get missedSeek => _position == _startedAt ? null : _position;

  /// Whether the film plays or stays paused after the switch.
  bool get playing => _playing;

  void togglePlaying() => _playing = !_playing;

  /// Moves the start of every source opened from now on to [position]; for
  /// the one already starting it becomes a [missedSeek].
  void seekTo(Duration position) => _position = position;

  Future<SwitchOutcome> switchTo(
    String url, {
    required String workingUrl,
    required Duration position,
    required bool playing,
  }) async {
    if (!isBusy) {
      _workingUrl = workingUrl;
      _position = position;
      _playing = playing;
    }
    final generation = ++_generation;

    var outcome = SwitchOutcome.switched;
    if (!await _start(url)) {
      if (generation != _generation) return SwitchOutcome.superseded;
      outcome = await _start(_workingUrl!)
          ? SwitchOutcome.reverted
          : SwitchOutcome.failed;
    }
    if (generation != _generation) return SwitchOutcome.superseded;

    // Still busy while pausing: the engine reports the new source as playing.
    if (!_playing && outcome != SwitchOutcome.failed) {
      await _pauseAt(_startedAt);
    }
    if (generation != _generation) return SwitchOutcome.superseded;

    _workingUrl = null;
    return outcome;
  }

  Future<bool> _start(String url) {
    _startedAt = _open(url, _position);
    return _playsOnPast(_startedAt);
  }
}
