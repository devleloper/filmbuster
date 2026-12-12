import 'package:filmbuster/core/config/app_config.dart';
import 'package:filmbuster/core/config/data_source_mode.dart';
import 'package:filmbuster/core/di/injector.dart';
import 'package:filmbuster/core/mode/app_mode_controller.dart';
import 'package:filmbuster/data/local/app_preferences_impl.dart';
import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:filmbuster/presentation/features/home/view/home_screen.dart';
import 'package:filmbuster/presentation/widgets/cinema/connect_server_view.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/disk_assets.dart';
import '../../../support/shared_preferences.dart';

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

  testWidgets('switching Demo to Cinema opens consent, persists version, and '
      'shows ConnectServerView when no server is saved', (tester) async {
    final prefs = AppPreferencesImpl(InMemorySharedPreferences());
    configureDependencies(
      mode: DataSourceMode.demo,
      bundle: DiskAssetBundle(),
      preferences: prefs,
      prober: _UnreachableProber(),
    );

    await tester.pumpWidget(afterSplash(const HomeScreen()));
    await pumpASecond(tester);

    await tester.tap(find.text('Cinema'));
    await tester.pumpAndSettle();

    expect(find.text('Before you enter Cinema'), findsOneWidget);

    await tester.tap(find.text('I understand, continue'));
    await tester.pumpAndSettle();

    expect(await prefs.acceptedConsentVersion(), kCinemaConsentVersion);
    expect(getIt<AppModeController>().mode, AppMode.cinema);
    expect(find.byType(ConnectServerView), findsOneWidget);

    await unmountApp(tester);
  });

  testWidgets('on public web (CINEMA_WEB=off), activating Cinema shows the '
      'self-host explainer without asking for consent', (tester) async {
    final prefs = AppPreferencesImpl(InMemorySharedPreferences());
    configureDependencies(
      mode: DataSourceMode.demo,
      bundle: DiskAssetBundle(),
      preferences: prefs,
      prober: _UnreachableProber(),
      isWeb: true,
      cinemaWebMode: CinemaWebMode.off,
    );

    await tester.pumpWidget(afterSplash(const HomeScreen()));
    await pumpASecond(tester);

    await tester.tap(find.text('Cinema'));
    await tester.pumpAndSettle();

    expect(find.text('Cinema runs on your own server'), findsOneWidget);
    expect(find.text('Before you enter Cinema'), findsNothing);
    expect(getIt<AppModeController>().mode, AppMode.demo);
    expect(await prefs.acceptedConsentVersion(), isNull);

    await unmountApp(tester);
  });
}
