import 'dart:async';

import 'package:filmbuster/presentation/features/player/vr/services/head_gesture_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  test(
    'HeadGestureDetector handles gyroscope stream errors gracefully',
    () async {
      final controller = StreamController<GyroscopeEvent>.broadcast();
      final detector = HeadGestureDetector(gyroscope: controller.stream);

      controller.addError(StateError('sensor unavailable'));
      await Future<void>.delayed(Duration.zero);

      detector.dispose();
      await controller.close();
    },
  );
}
