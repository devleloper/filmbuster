import 'package:filmbuster/presentation/features/player/models/playback_status.dart';
import 'package:filmbuster/presentation/features/player/services/playback_telemetry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'computes startup, seek latency, and rebuffering ratio accurately',
    () async {
      final telemetry = PlaybackTelemetry(correlationId: 'fb-test1234');
      telemetry.markPlayPressed();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      telemetry.markSessionReady();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      const started = PlaybackStatus(
        position: Duration(seconds: 1),
        duration: Duration(minutes: 60),
        buffer: Duration(seconds: 15),
        playing: true,
        buffering: false,
        width: 1920,
        height: 1080,
      );
      telemetry.observe(started, seeking: false);
      await Future<void>.delayed(const Duration(milliseconds: 25));
      telemetry.observe(started, seeking: false);

      // Forced rebuffer while playing.
      const stalled = PlaybackStatus(
        position: Duration(seconds: 2),
        duration: Duration(minutes: 60),
        buffer: Duration(seconds: 2),
        playing: true,
        buffering: true,
        width: 1920,
        height: 1080,
      );
      telemetry.observe(stalled, seeking: false);
      await Future<void>.delayed(const Duration(milliseconds: 15));
      telemetry.observe(started, seeking: false);

      // Seeking must not increment rebuffer count.
      telemetry.markSeekStarted();
      telemetry.observe(stalled, seeking: true);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      telemetry.markSeekLanded();

      final snap = telemetry.snapshot();
      expect(snap.correlationId, 'fb-test1234');
      expect(snap.startupMs, isNotNull);
      expect(snap.startupMs, greaterThanOrEqualTo(15));
      expect(snap.sessionNegotiationMs, isNotNull);
      expect(snap.rebufferCount, 1);
      expect(snap.totalRebufferMs, greaterThanOrEqualTo(10));
      expect(snap.watchDurationMs, greaterThanOrEqualTo(20));
      expect(snap.rebufferingRatio, greaterThan(0));
      expect(snap.rebufferingRatio, lessThan(1));
      expect(snap.lastSeekLatencyMs, isNotNull);
    },
  );
}
