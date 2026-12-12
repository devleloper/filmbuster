import 'dart:async';

import 'package:filmbuster/core/error/uncaught_error_handlers.dart';
import 'package:filmbuster/core/logging/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/debug_print.dart';

void main() {
  late List<FlutterErrorDetails> presented;

  setUp(() {
    final flutterOnError = FlutterError.onError;
    final platformOnError = PlatformDispatcher.instance.onError;
    final presentError = FlutterError.presentError;
    addTearDown(() {
      FlutterError.onError = flutterOnError;
      PlatformDispatcher.instance.onError = platformOnError;
      FlutterError.presentError = presentError;
    });
    presented = [];
    FlutterError.presentError = presented.add;
    recordDebugPrint();
  });

  test('an uncaught framework error lands in the recent log', () {
    installUncaughtErrorHandlers();

    FlutterError.onError!(
      FlutterErrorDetails(
        exception: StateError('framework-boom'),
        stack: StackTrace.fromString('#0 buildFrame (frame.dart:1)'),
      ),
    );

    final log = AppLogger.recent.export();
    expect(log, contains('framework-boom'));
    expect(log, contains('buildFrame'));
  });

  test('an uncaught framework error is presented once by Flutter', () {
    final lines = recordDebugPrint();
    installUncaughtErrorHandlers();

    FlutterError.onError!(
      FlutterErrorDetails(exception: StateError('framework-once')),
    );

    expect(presented.single.exception, isA<StateError>());
    expect(lines, isEmpty);
  });

  test('an uncaught platform error lands in the recent log and is handled', () {
    installUncaughtErrorHandlers();

    final handled = PlatformDispatcher.instance.onError!(
      StateError('platform-boom'),
      StackTrace.fromString('#0 channelCall (channel.dart:1)'),
    );

    expect(handled, isTrue);
    final log = AppLogger.recent.export();
    expect(log, contains('platform-boom'));
    expect(log, contains('channelCall'));
  });

  test('an uncaught platform error is presented like a framework error', () {
    installUncaughtErrorHandlers();

    PlatformDispatcher.instance.onError!(
      StateError('platform-shown'),
      StackTrace.empty,
    );

    expect('${presented.single.exception}', contains('platform-shown'));
  });

  test('the guarded zone records an async error it catches', () async {
    runInUncaughtErrorZone(() {
      scheduleMicrotask(() => throw StateError('zone-boom'));
    }, guarded: true);
    await pumpEventQueue();

    expect(AppLogger.recent.export(), contains('zone-boom'));
    expect('${presented.single.exception}', contains('zone-boom'));
  });

  test('outside the guarded zone the body runs as is', () {
    var ran = false;

    runInUncaughtErrorZone(() => ran = true, guarded: false);

    expect(ran, isTrue);
  });
}
