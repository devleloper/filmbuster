import 'package:filmbuster/main.dart' as app;
import 'package:filmbuster/presentation/widgets/movie_poster_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Starts the real app the way `main` does.
///
/// The app installs its own error handlers. Errors that reach
/// [FlutterError.onError] or [PlatformDispatcher.onError] still go to the app's
/// handler first and then to the test's [FlutterError.onError], so they fail
/// the test. On web the engine never calls [PlatformDispatcher.onError]; the
/// app's guarded zone catches async errors there and they do not fail the test.
/// Both handlers are restored when the test ends.
void launchApp() {
  final testOnError = FlutterError.onError;
  final testPlatformOnError = PlatformDispatcher.instance.onError;
  addTearDown(() {
    FlutterError.onError = testOnError;
    PlatformDispatcher.instance.onError = testPlatformOnError;
  });

  app.main();

  final appOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    appOnError?.call(details);
    testOnError?.call(details);
  };

  final appPlatformOnError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    appPlatformOnError?.call(error, stack);
    testOnError?.call(
      FlutterErrorDetails(exception: error, stack: stack, library: 'platform'),
    );
    return true;
  };
}

/// Pumps frames until [condition] holds or [timeout] passes; the app runs
/// endless animations, so `pumpAndSettle` would never return.
Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  required String description,
  Duration timeout = const Duration(seconds: 30),
  Duration step = const Duration(milliseconds: 100),
}) async {
  final elapsed = Stopwatch()..start();
  while (!condition()) {
    if (elapsed.elapsed > timeout) {
      fail('Timed out after ${timeout.inSeconds} s waiting for $description');
    }
    await tester.pump(step);
  }
  debugPrint('[it] $description after ${elapsed.elapsedMilliseconds} ms');
}

Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) => pumpUntil(
  tester,
  () => finder.evaluate().isNotEmpty,
  description: finder.describeMatch(Plurality.one),
  timeout: timeout,
);

/// The tappable poster card of a catalogue title in one of the Home rails.
Finder posterCard(String title) => find
    .ancestor(of: find.text(title), matching: find.byType(MoviePosterCard))
    .first;
