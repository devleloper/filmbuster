import 'package:filmbuster/core/app_ready/app_ready_notifier.dart';
import 'package:filmbuster/core/config/data_source_mode.dart';
import 'package:filmbuster/core/di/injector.dart';
import 'package:filmbuster/core/mode/app_mode_controller.dart';
import 'package:filmbuster/data/local/app_preferences_impl.dart';
import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:filmbuster/main.dart';
import 'package:filmbuster/presentation/features/about/view/about_screen.dart';
import 'package:filmbuster/presentation/widgets/cinema/connect_server_view.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';
import '../../support/disk_assets.dart';
import '../../support/shared_preferences.dart';

class _UnreachableProber implements ServerProber {
  @override
  Future<ServerProbeResult> probe(
    Uri baseUrl, {
    void Function(ServerProbeStep step, bool done)? onStep,
    ProbeCancellation? cancellation,
  }) async => const ServerProbeFailure(kind: ServerProbeErrorKind.unreachable);
}

void main() {
  tearDown(resetDependencies);

  testWidgets('FilmbusterApp rebuilds its router and subtree on mode switch '
      'and returns cleanly to Home', (tester) async {
    final prefs = AppPreferencesImpl(InMemorySharedPreferences());
    configureDependencies(
      mode: DataSourceMode.demo,
      bundle: DiskAssetBundle(),
      preferences: prefs,
      prober: _UnreachableProber(),
    );
    final controller = getIt<AppModeController>();
    final ready = AppReadyNotifier()..markSplashComplete();
    addTearDown(ready.dispose);

    await tester.pumpWidget(
      FilmbusterApp(appReadyNotifier: ready, modeController: controller),
    );
    await pumpASecond(tester);

    // Navigate away from Home into Settings → About, then switch mode to Cinema.
    await tester.tap(find.bySemanticsLabel('Settings'));
    await pumpASecond(tester);
    final aboutRow = find.text('About');
    await tester.ensureVisible(aboutRow);
    await tester.tap(aboutRow);
    await pumpASecond(tester);
    expect(find.byType(AboutScreen), findsOneWidget);

    await controller.acceptConsent();
    await controller.switchMode(AppMode.cinema);
    await pumpASecond(tester);

    // Navigation reset to Home and ConnectServerView is shown.
    expect(find.byType(AboutScreen), findsNothing);
    expect(find.byType(ConnectServerView), findsOneWidget);

    // Switching back to Demo rebuilds Home with the bundled catalogue.
    await controller.switchMode(AppMode.demo);
    await pumpASecond(tester);
    expect(find.byType(ConnectServerView), findsNothing);
    expect(find.text('Open movies'), findsOneWidget);

    await unmountApp(tester);
  });
}
