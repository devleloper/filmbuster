import 'dart:async';

import 'package:flutter/foundation.dart';

import '../logging/app_logger.dart';

const _log = AppLogger('Uncaught');

/// Records every error nothing else caught, from the framework and from the
/// platform, in [AppLogger.recent], and has Flutter present it: in full in
/// debug builds, as a summary otherwise.
///
/// The web engine never calls [PlatformDispatcher.onError]; there, uncaught
/// asynchronous errors are recorded only inside [runInUncaughtErrorZone].
void installUncaughtErrorHandlers() {
  FlutterError.onError = _report;
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    _reportPlatformError(error, stackTrace);
    return true;
  };
}

/// Runs [body] in a zone that reports its uncaught errors like
/// [installUncaughtErrorHandlers] does, when [guarded]; by default only on the
/// web. [body] initializes the binding itself, because the binding and
/// `runApp` must share a zone.
void runInUncaughtErrorZone(
  void Function() body, {
  @visibleForTesting bool guarded = kIsWeb,
}) {
  if (!guarded) return body();
  runZonedGuarded(body, _reportPlatformError);
}

void _reportPlatformError(Object error, StackTrace stackTrace) => _report(
  FlutterErrorDetails(exception: error, stack: stackTrace, library: 'platform'),
);

void _report(FlutterErrorDetails details) {
  FlutterError.presentError(details);
  _log.record(
    details.context?.toDescription() ?? '${details.library} error',
    details.exception,
    details.stack,
  );
}
