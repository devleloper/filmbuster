import 'package:filmbuster/presentation/features/player/models/playback_status.dart';
import 'package:filmbuster/presentation/features/player/services/adaptive_buffer_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AdaptiveBufferController', () {
    test(
      'promotes from startup to steady after sustained healthy playback',
      () {
        var nowMs = 0;
        final controller = AdaptiveBufferController(nowMs: () => nowMs);
        expect(controller.current, AdaptiveBufferProfile.startup);

        const healthy = PlaybackStatus(
          position: Duration(seconds: 2),
          duration: Duration(minutes: 90),
          buffer: Duration(seconds: 18),
          playing: true,
          buffering: false,
          width: 1920,
          height: 1080,
        );

        expect(controller.observe(healthy, seeking: false), isNull);
        nowMs = 8500;
        expect(
          controller.observe(healthy, seeking: false),
          AdaptiveBufferProfile.steady,
        );
      },
    );

    test('escalates to conservative then emergency on stalls and recovers', () {
      var nowMs = 1000;
      final controller = AdaptiveBufferController(nowMs: () => nowMs);

      const rebuffering = PlaybackStatus(
        position: Duration(seconds: 20),
        duration: Duration(minutes: 90),
        buffer: Duration(seconds: 21),
        playing: true,
        buffering: true,
        width: 1920,
        height: 1080,
      );

      expect(
        controller.observe(rebuffering, seeking: false),
        AdaptiveBufferProfile.conservative,
      );
      expect(
        controller.observe(rebuffering, seeking: false),
        AdaptiveBufferProfile.emergency,
      );

      // Recovers to steady once forward buffer stays healthy for 45s.
      nowMs += 46000;
      const recovered = PlaybackStatus(
        position: Duration(seconds: 70),
        duration: Duration(minutes: 90),
        buffer: Duration(seconds: 95),
        playing: true,
        buffering: false,
        width: 1920,
        height: 1080,
      );
      expect(
        controller.observe(recovered, seeking: false),
        AdaptiveBufferProfile.steady,
      );
    });

    test(
      'predicts buffer underrun after consecutive low-forward observations',
      () {
        const nowMs = 0;
        final controller = AdaptiveBufferController(nowMs: () => nowMs);

        const lowForward = PlaybackStatus(
          position: Duration(seconds: 10),
          duration: Duration(minutes: 90),
          buffer: Duration(seconds: 12),
          playing: true,
          buffering: false,
          width: 1920,
          height: 1080,
        );

        expect(controller.observe(lowForward, seeking: false), isNull);
        expect(controller.observe(lowForward, seeking: false), isNull);
        expect(
          controller.observe(lowForward, seeking: false),
          AdaptiveBufferProfile.conservative,
        );
      },
    );

    test('ignores buffering caused by active seeking', () {
      final controller = AdaptiveBufferController();
      const seekingStatus = PlaybackStatus(
        position: Duration(seconds: 10),
        duration: Duration(minutes: 90),
        buffer: Duration(seconds: 10),
        playing: true,
        buffering: true,
        width: 1920,
        height: 1080,
      );
      expect(controller.observe(seekingStatus, seeking: true), isNull);
      expect(controller.current, AdaptiveBufferProfile.startup);
    });
  });
}
