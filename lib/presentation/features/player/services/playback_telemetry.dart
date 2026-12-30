import 'dart:math' as math;

import '../../../../core/logging/app_logger.dart';
import '../models/playback_status.dart';

/// Immutable snapshot of end-to-end playback KPIs for one viewing session.
class PlaybackTelemetrySnapshot {
  const PlaybackTelemetrySnapshot({
    required this.correlationId,
    required this.startupMs,
    required this.sessionNegotiationMs,
    required this.rebufferCount,
    required this.totalRebufferMs,
    required this.watchDurationMs,
    required this.lastSeekLatencyMs,
    required this.errorCount,
  });

  final String correlationId;
  final int? startupMs;
  final int? sessionNegotiationMs;
  final int rebufferCount;
  final int totalRebufferMs;
  final int watchDurationMs;
  final int? lastSeekLatencyMs;
  final int errorCount;

  /// Forced rebuffering time divided by total watched time (excluding user
  /// pauses and seeks), in `[0.0, 1.0]`.
  double get rebufferingRatio {
    final denom = watchDurationMs + totalRebufferMs;
    if (denom <= 0) return 0.0;
    return (totalRebufferMs / denom).clamp(0.0, 1.0);
  }
}

/// Monotonic end-to-end telemetry collector tracking every stage from pressing
/// Play to First Frame Rendered, seek latency, and forced rebuffering ratio.
class PlaybackTelemetry {
  PlaybackTelemetry({String? correlationId, Stopwatch Function()? stopwatch})
    : correlationId = correlationId ?? _newCorrelationId(),
      _clock = (stopwatch ?? Stopwatch.new)();

  static const _log = AppLogger('PlaybackTelemetry');
  static final _rng = math.Random();

  final String correlationId;
  final Stopwatch _clock;

  int? _playPressedMs;
  int? _sessionReadyMs;
  int? _firstFrameMs;
  int? _rebufferStartMs;
  int? _seekStartMs;
  int? _lastSeekLatencyMs;
  int? _lastPlayingTickMs;

  int _rebufferCount = 0;
  int _totalRebufferMs = 0;
  int _watchDurationMs = 0;
  int _errorCount = 0;

  void markPlayPressed() {
    if (!_clock.isRunning) _clock.start();
    _playPressedMs = _clock.elapsedMilliseconds;
    _sessionReadyMs = null;
    _firstFrameMs = null;
    _rebufferStartMs = null;
    _lastPlayingTickMs = null;
  }

  void markSessionReady() {
    if (!_clock.isRunning) _clock.start();
    _sessionReadyMs = _clock.elapsedMilliseconds;
  }

  void markSeekStarted() {
    if (!_clock.isRunning) _clock.start();
    _endRebuffer();
    _seekStartMs = _clock.elapsedMilliseconds;
    _lastPlayingTickMs = null;
  }

  void markSeekLanded() {
    final start = _seekStartMs;
    if (start == null) return;
    _seekStartMs = null;
    _lastSeekLatencyMs = (_clock.elapsedMilliseconds - start).clamp(0, 600000);
    _log.debug('[$correlationId] seek_landed latency_ms=$_lastSeekLatencyMs');
  }

  void markError() {
    _errorCount++;
  }

  /// Observes a [PlaybackStatus] transition; updates first-frame, watch time,
  /// and forced rebuffering counters (never counting user pauses or seeks).
  void observe(PlaybackStatus status, {required bool seeking}) {
    if (!_clock.isRunning) return;
    final now = _clock.elapsedMilliseconds;

    if (_firstFrameMs == null && status.hasStarted) {
      _firstFrameMs = now;
      final snap = snapshot();
      _log.debug(
        '[$correlationId] first_frame startup_ms=${snap.startupMs} '
        'session_ms=${snap.sessionNegotiationMs} '
        'res=${status.width ?? 0}x${status.height ?? 0}',
      );
    }

    if (_firstFrameMs == null) return;

    if (seeking) {
      _endRebuffer();
      _lastPlayingTickMs = null;
      return;
    }

    if (status.playing && status.buffering) {
      _lastPlayingTickMs = null;
      if (_rebufferStartMs == null) {
        _rebufferStartMs = now;
        _rebufferCount++;
      }
      return;
    }

    if (status.playing && !status.buffering) {
      _endRebuffer();
      final prev = _lastPlayingTickMs;
      if (prev != null && now > prev) {
        _watchDurationMs += (now - prev).clamp(0, 5000);
      }
      _lastPlayingTickMs = now;
      return;
    }

    // User paused or completed.
    _endRebuffer();
    _lastPlayingTickMs = null;
  }

  PlaybackTelemetrySnapshot snapshot() {
    final pressed = _playPressedMs;
    return PlaybackTelemetrySnapshot(
      correlationId: correlationId,
      startupMs: (pressed != null && _firstFrameMs != null)
          ? (_firstFrameMs! - pressed).clamp(0, 600000)
          : null,
      sessionNegotiationMs: (pressed != null && _sessionReadyMs != null)
          ? (_sessionReadyMs! - pressed).clamp(0, 600000)
          : null,
      rebufferCount: _rebufferCount,
      totalRebufferMs: _totalRebufferMs,
      watchDurationMs: _watchDurationMs,
      lastSeekLatencyMs: _lastSeekLatencyMs,
      errorCount: _errorCount,
    );
  }

  void logSummary() {
    _endRebuffer();
    final snap = snapshot();
    _log.debug(
      '[$correlationId] summary startup_ms=${snap.startupMs ?? -1} '
      'watch_ms=${snap.watchDurationMs} rebuffers=${snap.rebufferCount} '
      'rebuffer_ms=${snap.totalRebufferMs} '
      'rebuffer_ratio=${(snap.rebufferingRatio * 100).toStringAsFixed(2)}% '
      'errors=${snap.errorCount}',
    );
  }

  void _endRebuffer() {
    final start = _rebufferStartMs;
    if (start == null) return;
    _rebufferStartMs = null;
    final dur = (_clock.elapsedMilliseconds - start).clamp(0, 600000);
    _totalRebufferMs += dur;
  }

  static String _newCorrelationId() {
    final hex = List<String>.generate(
      8,
      (_) => _rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return 'fb-$hex';
  }
}
