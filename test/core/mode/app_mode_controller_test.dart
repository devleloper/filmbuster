import 'package:filmbuster/core/mode/app_mode_controller.dart';
import 'package:filmbuster/data/local/app_preferences_impl.dart';
import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/models/server_capabilities.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/shared_preferences.dart';

class _FakeServerProber implements ServerProber {
  _FakeServerProber(this._handler);

  final Future<ServerProbeResult> Function(Uri baseUrl) _handler;
  final List<Uri> probed = [];

  @override
  Future<ServerProbeResult> probe(
    Uri baseUrl, {
    void Function(ServerProbeStep step, bool done)? onStep,
    ProbeCancellation? cancellation,
  }) {
    probed.add(baseUrl);
    return _handler(baseUrl);
  }
}

const _capabilities = ServerCapabilities(
  version: '1.3.0',
  providers: ['openmovies', 'library'],
  features: ServerFeatures(library: true, watchProviders: true),
);

void main() {
  test('starts in Demo when stored mode is Cinema but consent is outdated or '
      'missing', () async {
    final prefs = AppPreferencesImpl(
      InMemorySharedPreferences({
        'app.mode': 'cinema',
        'cinema.consent_version': 'cinema-consent-0',
        'cinema.server_address': 'https://media.home.arpa',
      }),
    );
    final scopes = <(AppMode, Uri?)>[];
    final controller = AppModeController(
      preferences: prefs,
      prober: _FakeServerProber(
        (uri) async => ServerProbeSuccess(
          normalizedUri: uri,
          serverVersion: '1.3.0',
          capabilities: _capabilities,
        ),
      ),
      applyScope: (mode, url) async => scopes.add((mode, url)),
    );

    await controller.initialize();

    expect(controller.mode, AppMode.demo);
    expect(controller.hasCurrentConsent, isFalse);
    expect(controller.serverAddress, Uri.parse('https://media.home.arpa'));
    expect(scopes, [(AppMode.demo, null)]);
  });

  test('starts connected in Cinema when consent matches and saved server is '
      'reachable', () async {
    final prefs = AppPreferencesImpl(
      InMemorySharedPreferences({
        'app.mode': 'cinema',
        'cinema.consent_version': kCinemaConsentVersion,
        'cinema.server_address': 'https://media.home.arpa',
      }),
    );
    final scopes = <(AppMode, Uri?)>[];
    final controller = AppModeController(
      preferences: prefs,
      prober: _FakeServerProber(
        (uri) async => ServerProbeSuccess(
          normalizedUri: uri,
          serverVersion: '1.3.0',
          capabilities: _capabilities,
        ),
      ),
      applyScope: (mode, url) async => scopes.add((mode, url)),
    );

    await controller.initialize();

    expect(controller.mode, AppMode.cinema);
    expect(controller.isServerConnected, isTrue);
    expect(controller.needsServerSetup, isFalse);
    expect(controller.capabilities, _capabilities);
    expect(scopes, [(AppMode.cinema, Uri.parse('https://media.home.arpa'))]);
  });

  test(
    'starts in Cinema setup state when saved server is unreachable',
    () async {
      final prefs = AppPreferencesImpl(
        InMemorySharedPreferences({
          'app.mode': 'cinema',
          'cinema.consent_version': kCinemaConsentVersion,
          'cinema.server_address': 'https://media.home.arpa',
        }),
      );
      final controller = AppModeController(
        preferences: prefs,
        prober: _FakeServerProber(
          (_) async =>
              const ServerProbeFailure(kind: ServerProbeErrorKind.unreachable),
        ),
        applyScope: (_, _) async {},
      );

      await controller.initialize();

      expect(controller.mode, AppMode.cinema);
      expect(controller.isServerConnected, isFalse);
      expect(controller.needsServerSetup, isTrue);
      expect(controller.connectionError, isNotNull);
    },
  );

  test('CINEMA_WEB=off blocks Cinema on startup and on switchMode', () async {
    final prefs = AppPreferencesImpl(
      InMemorySharedPreferences({
        'app.mode': 'cinema',
        'cinema.consent_version': kCinemaConsentVersion,
      }),
    );
    final controller = AppModeController(
      preferences: prefs,
      prober: _FakeServerProber(
        (uri) async => ServerProbeSuccess(
          normalizedUri: uri,
          serverVersion: '1.3.0',
          capabilities: _capabilities,
        ),
      ),
      applyScope: (_, _) async {},
      isCinemaBlockedOnWeb: true,
    );

    await controller.initialize();
    expect(controller.mode, AppMode.demo);

    await controller.switchMode(AppMode.cinema);
    expect(controller.mode, AppMode.demo);
    expect(controller.scopeGeneration, 0);
  });

  test('CINEMA_WEB=same-origin probes sameOriginUri automatically', () async {
    final prefs = AppPreferencesImpl(
      InMemorySharedPreferences({
        'app.mode': 'cinema',
        'cinema.consent_version': kCinemaConsentVersion,
      }),
    );
    final origin = Uri.parse('https://cinema.home.arpa');
    final prober = _FakeServerProber(
      (uri) async => ServerProbeSuccess(
        normalizedUri: uri,
        serverVersion: '1.3.0',
        capabilities: _capabilities,
      ),
    );
    final controller = AppModeController(
      preferences: prefs,
      prober: prober,
      applyScope: (_, _) async {},
      isSameOriginWeb: true,
      sameOriginUri: origin,
    );

    await controller.initialize();
    expect(prober.probed, [origin]);
    expect(controller.mode, AppMode.cinema);
    expect(controller.isServerConnected, isTrue);
    expect(controller.serverAddress, origin);
  });

  test('acceptConsent persists current version and switchMode increments '
      'scopeGeneration', () async {
    final prefs = AppPreferencesImpl(InMemorySharedPreferences());
    final serverUri = Uri.parse('https://media.home.arpa');
    final controller = AppModeController(
      preferences: prefs,
      prober: _FakeServerProber(
        (uri) async => ServerProbeSuccess(
          normalizedUri: uri,
          serverVersion: '1.3.0',
          capabilities: _capabilities,
        ),
      ),
      applyScope: (_, _) async {},
    );

    await controller.acceptConsent();
    expect(await prefs.acceptedConsentVersion(), kCinemaConsentVersion);
    expect(controller.hasCurrentConsent, isTrue);

    await controller.connectServer(serverUri, _capabilities);
    expect(controller.mode, AppMode.cinema);
    expect(controller.isServerConnected, isTrue);
    expect(controller.scopeGeneration, 1);
    expect(await prefs.mode(), AppMode.cinema);
    expect(await prefs.serverAddress(), serverUri);

    await controller.switchMode(AppMode.demo);
    expect(controller.mode, AppMode.demo);
    expect(controller.isServerConnected, isFalse);
    expect(controller.scopeGeneration, 2);
    expect(await prefs.mode(), AppMode.demo);
    // Saved server address remains persisted for next switch back to Cinema.
    expect(await prefs.serverAddress(), serverUri);
  });

  group('Cinema Mode consent enforcement and defaults', () {
    test(
      'clean install stays in Demo Mode and never auto-accepts consent even when defaultToCinema is true',
      () async {
        final prefs = AppPreferencesImpl(InMemorySharedPreferences());
        final serverUri = Uri.parse('https://cinema.home.arpa');
        final prober = _FakeServerProber(
          (uri) async => ServerProbeSuccess(
            normalizedUri: uri,
            serverVersion: '1.3.0',
            capabilities: _capabilities,
          ),
        );
        final controller = AppModeController(
          preferences: prefs,
          prober: prober,
          applyScope: (_, _) async {},
          defaultToCinema: true,
        );

        await controller.initialize(fallbackServerUrl: serverUri);

        expect(controller.mode, AppMode.demo);
        expect(controller.isServerConnected, isFalse);
        expect(controller.hasCurrentConsent, isFalse);
        expect(await prefs.acceptedConsentVersion(), isNull);
        expect(prober.probed, isEmpty);
      },
    );

    test(
      'opens Cinema Mode when consent was already accepted and defaultToCinema is true',
      () async {
        final prefs = AppPreferencesImpl(
          InMemorySharedPreferences({
            'cinema.consent_version': kCinemaConsentVersion,
          }),
        );
        final serverUri = Uri.parse('https://cinema.home.arpa');
        final controller = AppModeController(
          preferences: prefs,
          prober: _FakeServerProber(
            (uri) async => ServerProbeSuccess(
              normalizedUri: uri,
              serverVersion: '1.3.0',
              capabilities: _capabilities,
            ),
          ),
          applyScope: (_, _) async {},
          defaultToCinema: true,
        );

        await controller.initialize(fallbackServerUrl: serverUri);

        expect(controller.mode, AppMode.cinema);
        expect(controller.isServerConnected, isTrue);
        expect(controller.hasCurrentConsent, isTrue);
        expect(controller.serverAddress, serverUri);
      },
    );

    test(
      'preserves explicit user choice of Demo across restarts without overwriting',
      () async {
        final store = InMemorySharedPreferences({
          'cinema.consent_version': kCinemaConsentVersion,
        });
        final prefs = AppPreferencesImpl(store);
        final serverUri = Uri.parse('https://cinema.home.arpa');
        final prober = _FakeServerProber(
          (uri) async => ServerProbeSuccess(
            normalizedUri: uri,
            serverVersion: '1.3.0',
            capabilities: _capabilities,
          ),
        );

        final firstSession = AppModeController(
          preferences: prefs,
          prober: prober,
          applyScope: (_, _) async {},
          defaultToCinema: true,
        );
        await firstSession.initialize(fallbackServerUrl: serverUri);
        expect(firstSession.mode, AppMode.cinema);

        // User explicitly switches to Demo.
        await firstSession.switchMode(AppMode.demo);
        expect(firstSession.mode, AppMode.demo);

        // Next app launch must keep the explicit Demo choice.
        final secondSession = AppModeController(
          preferences: prefs,
          prober: prober,
          applyScope: (_, _) async {},
          defaultToCinema: true,
        );
        await secondSession.initialize(fallbackServerUrl: serverUri);
        expect(secondSession.mode, AppMode.demo);
      },
    );

    test(
      'stays in Cinema Mode with error when consented backend is unreachable (never falls back to Demo)',
      () async {
        final prefs = AppPreferencesImpl(
          InMemorySharedPreferences({
            'cinema.consent_version': kCinemaConsentVersion,
          }),
        );
        final serverUri = Uri.parse('https://cinema.home.arpa');
        final controller = AppModeController(
          preferences: prefs,
          prober: _FakeServerProber(
            (_) async => const ServerProbeFailure(
              kind: ServerProbeErrorKind.unreachable,
            ),
          ),
          applyScope: (_, _) async {},
          defaultToCinema: true,
        );

        await controller.initialize(fallbackServerUrl: serverUri);

        expect(controller.mode, AppMode.cinema);
        expect(controller.isServerConnected, isFalse);
        expect(
          controller.connectionError?.kind,
          ServerProbeErrorKind.unreachable,
        );
      },
    );

    test(
      'official build prompts onboarding consent once and auto-connects without manual URL entry',
      () async {
        final prefs = AppPreferencesImpl(InMemorySharedPreferences());
        final serverUri = Uri.parse('https://cinema.example.org');
        final prober = _FakeServerProber(
          (uri) async => ServerProbeSuccess(
            normalizedUri: uri,
            serverVersion: '1.3.0',
            capabilities: _capabilities,
          ),
        );
        final controller = AppModeController(
          preferences: prefs,
          prober: prober,
          applyScope: (_, _) async {},
          defaultToCinema: true,
          isOfficialBuild: true,
        );

        await controller.initialize(fallbackServerUrl: serverUri);

        // Clean launch starts in Demo with zero network calls, ready to prompt consent once.
        expect(controller.mode, AppMode.demo);
        expect(controller.hasOfficialAutoServer, isTrue);
        expect(controller.needsOfficialOnboardingConsent, isTrue);
        expect(prober.probed, isEmpty);

        // User accepts consent -> auto-connects to build-time endpoint with zero manual URL entry.
        await controller.acceptConsent();
        await controller.switchMode(AppMode.cinema);

        expect(controller.mode, AppMode.cinema);
        expect(controller.isServerConnected, isTrue);
        expect(controller.serverAddress, serverUri);
        expect(controller.needsOfficialOnboardingConsent, isFalse);
        expect(prober.probed, [serverUri]);
      },
    );

    test(
      'declining official onboarding consent persists explicit Demo and does not re-prompt',
      () async {
        final prefs = AppPreferencesImpl(InMemorySharedPreferences());
        final serverUri = Uri.parse('https://cinema.example.org');
        final controller = AppModeController(
          preferences: prefs,
          prober: _FakeServerProber((_) async => throw UnimplementedError()),
          applyScope: (_, _) async {},
          defaultToCinema: true,
          isOfficialBuild: true,
        );

        await controller.initialize(fallbackServerUrl: serverUri);
        expect(controller.needsOfficialOnboardingConsent, isTrue);

        await controller.declineOfficialOnboardingConsent();
        expect(controller.needsOfficialOnboardingConsent, isFalse);

        final relaunch = AppModeController(
          preferences: prefs,
          prober: _FakeServerProber((_) async => throw UnimplementedError()),
          applyScope: (_, _) async {},
          defaultToCinema: true,
          isOfficialBuild: true,
        );
        await relaunch.initialize(fallbackServerUrl: serverUri);
        expect(relaunch.mode, AppMode.demo);
        expect(relaunch.needsOfficialOnboardingConsent, isFalse);
      },
    );

    test(
      'migrates saved legacy host to official HTTPS endpoint while preserving user data',
      () async {
        final store = InMemorySharedPreferences({
          'cinema.consent_version': kCinemaConsentVersion,
          'cinema.server_address': 'https://old-vpn.example.test:8443',
          'playback_position.cinema.45745': 240000,
        });
        final prefs = AppPreferencesImpl(store);
        final newUri = Uri.parse('https://cinema.example.org');
        final prober = _FakeServerProber(
          (uri) async => ServerProbeSuccess(
            normalizedUri: uri,
            serverVersion: '1.3.0',
            capabilities: _capabilities,
          ),
        );
        final controller = AppModeController(
          preferences: prefs,
          prober: prober,
          applyScope: (_, _) async {},
          defaultToCinema: true,
          isOfficialBuild: true,
          legacyMigrationHosts: const {'old-vpn.example.test'},
        );

        await controller.initialize(fallbackServerUrl: newUri);

        expect(controller.mode, AppMode.cinema);
        expect(controller.isServerConnected, isTrue);
        expect(controller.serverAddress, newUri);
        expect(await prefs.serverAddress(), newUri);
        expect(
          await prefs.playbackPosition(AppMode.cinema, 45745),
          const Duration(seconds: 240),
        );
      },
    );
  });
}
