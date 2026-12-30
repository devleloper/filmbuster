import 'package:filmbuster/core/app_ready/app_ready_notifier.dart';
import 'package:filmbuster/core/app_ready/app_ready_scope.dart';
import 'package:filmbuster/presentation/features/splash/view/app_splash_overlay.dart';
import 'package:filmbuster/presentation/features/splash/widgets/splash_logo_animated.dart';
import 'package:filmbuster/presentation/features/splash/widgets/splash_logo_static.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'AppSplashOverlay never replays after splashComplete is true (mode switch)',
    (tester) async {
      final notifier = AppReadyNotifier()
        ..markReady()
        ..markSplashComplete();
      addTearDown(notifier.dispose);

      await tester.pumpWidget(
        AppReadyScope(
          notifier: notifier,
          child: const MaterialApp(
            home: AppSplashOverlay(
              key: ValueKey('cinema-1'),
              child: Text('Home content'),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Home content'), findsOneWidget);
      expect(find.byType(SplashLogoStatic), findsNothing);
      expect(find.byType(SplashLogoAnimated), findsNothing);
    },
  );
}
