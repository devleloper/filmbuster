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

  group('Cinema Mode production defaults and migration', () {
    test(
      'clean install opens directly in Cinema Mode and connects to configured server',
      () async {
        final prefs = AppPreferencesImpl(InMemorySharedPreferences());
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
      'invalid or corrupted stored mode falls back to Cinema Mode',
      () async {
        final prefs = AppPreferencesImpl(
          InMemorySharedPreferences({'app.mode': 'corrupted-mode'}),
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
      },
    );

    test(
      'migrates legacy implicit Demo default once while preserving playback position',
      () async {
        final store = InMemorySharedPreferences({
          'app.mode': 'demo',
          'playback_position.demo.45745': 120000,
        });
        final prefs = AppPreferencesImpl(store);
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
        expect(
          await prefs.playbackPosition(AppMode.demo, 45745),
          const Duration(seconds: 120),
        );
      },
    );

    test(
      'preserves explicit user choice of Demo across restarts without overwriting',
      () async {
        final store = InMemorySharedPreferences();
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
      'stays in Cinema Mode with error when backend is unreachable (never falls back to Demo)',
      () async {
        final prefs = AppPreferencesImpl(InMemorySharedPreferences());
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
  });
}
