import '../models/playback_status.dart';

/// Named dynamic buffer tiers coordinated between the player and server.
enum AdaptiveBufferTier {
  /// Minimal startup pause and fast demuxer fill for sub-second first frame.
  startup,

  /// Balanced forward and back buffer once playback is steady.
  steady,

  /// Larger forward cushion and deeper readahead for jittery/unstable networks.
  conservative,

  /// Maximum protective cushion after repeated stalls or predicted underruns.
  emergency,
}

/// Concrete libmpv/player buffer parameters for one [AdaptiveBufferTier].
class AdaptiveBufferProfile {
  const AdaptiveBufferProfile({
    required this.tier,
    required this.cacheSecs,
    required this.cachePauseWaitSec,
    required this.demuxerMaxBytesMiB,
    required this.demuxerMaxBackBytesMiB,
    required this.demuxerReadaheadSecs,
  });

  final AdaptiveBufferTier tier;
  final int cacheSecs;
  final double cachePauseWaitSec;
  final int demuxerMaxBytesMiB;
  final int demuxerMaxBackBytesMiB;
  final int demuxerReadaheadSecs;

  /// Fast startup: start rendering as soon as 0.5s of frames are buffered.
  static const AdaptiveBufferProfile startup = AdaptiveBufferProfile(
    tier: AdaptiveBufferTier.startup,
    cacheSecs: 45,
    cachePauseWaitSec: 0.5,
    demuxerMaxBytesMiB: 48,
    demuxerMaxBackBytesMiB: 16,
    demuxerReadaheadSecs: 25,
  );

  /// Steady playback: deep cushion without excessive RAM consumption.
  static const AdaptiveBufferProfile steady = AdaptiveBufferProfile(
    tier: AdaptiveBufferTier.steady,
    cacheSecs: 120,
    cachePauseWaitSec: 1.0,
    demuxerMaxBytesMiB: 96,
    demuxerMaxBackBytesMiB: 24,
    demuxerReadaheadSecs: 60,
  );

  /// Conservative tier for unstable networks or first unexpected stall.
  static const AdaptiveBufferProfile conservative = AdaptiveBufferProfile(
    tier: AdaptiveBufferTier.conservative,
    cacheSecs: 180,
    cachePauseWaitSec: 2.0,
    demuxerMaxBytesMiB: 128,
    demuxerMaxBackBytesMiB: 32,
    demuxerReadaheadSecs: 120,
  );

  /// Emergency tier after multiple stalls or sustained low forward buffer.
  static const AdaptiveBufferProfile emergency = AdaptiveBufferProfile(
    tier: AdaptiveBufferTier.emergency,
    cacheSecs: 240,
    cachePauseWaitSec: 3.0,
    demuxerMaxBytesMiB: 160,
    demuxerMaxBackBytesMiB: 32,
    demuxerReadaheadSecs: 180,
  );

  /// Converts to native libmpv property key/value pairs.
  Map<String, String> toMpvProperties() => {
    'cache-secs': '$cacheSecs',
    'cache-pause-wait': cachePauseWaitSec.toStringAsFixed(1),
    'demuxer-max-bytes': '${demuxerMaxBytesMiB}MiB',
    'demuxer-max-back-bytes': '${demuxerMaxBackBytesMiB}MiB',
    'demuxer-readahead-secs': '$demuxerReadaheadSecs',
  };

  @override
  bool operator ==(Object other) =>
      other is AdaptiveBufferProfile && other.tier == tier;

  @override
  int get hashCode => tier.hashCode;
}

/// Optional engine capability for applying dynamic buffer profiles at runtime.
abstract interface class AdaptiveBufferConfigurable {
  Future<void> applyBufferProfile(AdaptiveBufferProfile profile);
}

/// Observes live [PlaybackStatus] updates and selects the optimal
/// [AdaptiveBufferProfile] based on buffer health, underrun prediction, and
/// rebuffering history.
class AdaptiveBufferController {
  AdaptiveBufferController({int Function()? nowMs})
    : _nowMs = nowMs ?? _systemNowMs;

  static int _systemNowMs() => DateTime.now().millisecondsSinceEpoch;

  static const int _promoteToSteadyAfterMs = 8000;
  static const int _recoverFromConservativeAfterMs = 45000;
  static const int _underrunWarnMs = 3000;
  static const int _healthyForwardMs = 10000;
  static const int _lowBufferStreakThreshold = 3;

  final int Function() _nowMs;

  AdaptiveBufferProfile _current = AdaptiveBufferProfile.startup;
  int? _firstHealthyAtMs;
  int? _lastStallAtMs;
  int _stallCount = 0;
  int _lowBufferStreak = 0;

  AdaptiveBufferProfile get current => _current;
  int get stallCount => _stallCount;

  /// Resets state when opening a brand new source.
  void reset() {
    _current = AdaptiveBufferProfile.startup;
    _firstHealthyAtMs = null;
    _lastStallAtMs = null;
    _stallCount = 0;
    _lowBufferStreak = 0;
  }

  /// Evaluates [status] and returns a new [AdaptiveBufferProfile] whenever the
  /// active buffer tier should change, or `null` if unchanged.
  AdaptiveBufferProfile? observe(
    PlaybackStatus status, {
    required bool seeking,
  }) {
    if (seeking || !status.hasStarted) return null;
    final now = _nowMs();
    final forwardMs =
        (status.buffer.inMilliseconds - status.position.inMilliseconds).clamp(
          0,
          3600000,
        );

    // Forced rebuffering while actively playing triggers immediate escalation.
    if (status.buffering && status.playing) {
      return recordStall();
    }

    // Buffer underrun prediction: forward cushion below 3s repeatedly.
    if (status.playing && forwardMs < _underrunWarnMs) {
      _lowBufferStreak++;
      if (_lowBufferStreak >= _lowBufferStreakThreshold) {
        _lowBufferStreak = 0;
        return _escalate(now);
      }
      return null;
    }

    _lowBufferStreak = 0;

    if (status.playing && !status.buffering) {
      _firstHealthyAtMs ??= now;
      if (_current.tier == AdaptiveBufferTier.startup &&
          now - _firstHealthyAtMs! >= _promoteToSteadyAfterMs) {
        _current = AdaptiveBufferProfile.steady;
        return _current;
      }
      if ((_current.tier == AdaptiveBufferTier.conservative ||
              _current.tier == AdaptiveBufferTier.emergency) &&
          forwardMs >= _healthyForwardMs &&
          _lastStallAtMs != null &&
          now - _lastStallAtMs! >= _recoverFromConservativeAfterMs) {
        _current = AdaptiveBufferProfile.steady;
        return _current;
      }
    }
    return null;
  }

  /// Explicitly escalates buffer tier on a detected stall or network drop.
  AdaptiveBufferProfile? recordStall() {
    final now = _nowMs();
    _stallCount++;
    _lastStallAtMs = now;
    return _escalate(now);
  }

  AdaptiveBufferProfile? _escalate(int now) {
    _lastStallAtMs = now;
    final next = _stallCount >= 2
        ? AdaptiveBufferProfile.emergency
        : AdaptiveBufferProfile.conservative;
    if (next == _current) return null;
    _current = next;
    return _current;
  }
}
