import 'dart:async';

import 'package:filmbuster/domain/models/server_capabilities.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:filmbuster/presentation/widgets/cinema/connect_server_view.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:filmbuster/presentation/widgets/app_text_field.dart';
import 'package:filmbuster/presentation/widgets/glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';
import '../../support/focus.dart';
import '../../support/inter.dart';
import '../../support/test_view.dart';

class _StubProber implements ServerProber {
  _StubProber(this._handler);

  final Future<ServerProbeResult> Function(
    Uri baseUrl,
    void Function(ServerProbeStep step, bool done)? onStep,
    ProbeCancellation? cancellation,
  )
  _handler;

  @override
  Future<ServerProbeResult> probe(
    Uri baseUrl, {
    void Function(ServerProbeStep step, bool done)? onStep,
    ProbeCancellation? cancellation,
  }) => _handler(baseUrl, onStep, cancellation);
}

const _capabilities = ServerCapabilities(
  version: '1.3.0',
  providers: ['openmovies', 'library'],
  features: ServerFeatures(library: true),
);

void main() {
  setUpAll(loadInter);

  testWidgets('validates empty, malformed, query, and public http addresses '
      'before probing', (tester) async {
    var probes = 0;
    await tester.pumpWidget(
      inApp(
        ConnectServerView(
          prober: _StubProber((_, _, _) async {
            probes++;
            return const ServerProbeFailure(
              kind: ServerProbeErrorKind.unreachable,
            );
          }),
          onConnected: (_, _) {},
          onBackToDemo: () {},
        ),
      ),
    );

    await tester.tap(find.text('Connect'));
    await tester.pump();
    expect(find.text("Enter your server's address."), findsOneWidget);
    expect(probes, 0);

    await tester.enterText(find.byType(TextField), 'http://public.example.com');
    await tester.tap(find.text('Connect'));
    await tester.pump();
    expect(
      find.text('Use https for servers outside your home network.'),
      findsOneWidget,
    );
    expect(probes, 0);

    await tester.enterText(
      find.byType(TextField),
      'https://media.home.arpa?x=1',
    );
    await tester.pump();
    expect(find.text('Remove everything after ? or #.'), findsOneWidget);
  });

  testWidgets('connects to a valid private http server and calls onConnected', (
    tester,
  ) async {
    Uri? connectedUri;
    ServerCapabilities? connectedCaps;

    await tester.pumpWidget(
      inApp(
        ConnectServerView(
          prober: _StubProber((uri, onStep, _) async {
            onStep?.call(ServerProbeStep.health, true);
            onStep?.call(ServerProbeStep.capabilities, true);
            return ServerProbeSuccess(
              normalizedUri: uri,
              serverVersion: '1.3.0',
              capabilities: _capabilities,
            );
          }),
          onConnected: (uri, caps) {
            connectedUri = uri;
            connectedCaps = caps;
          },
          onBackToDemo: () {},
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'http://192.168.1.50:8080');
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();

    expect(connectedUri, Uri.parse('http://192.168.1.50:8080'));
    expect(connectedCaps, _capabilities);
  });

  testWidgets('shows checklist while probing and Cancel aborts the in-flight '
      'probe', (tester) async {
    final completer = Completer<ServerProbeResult>();
    ProbeCancellation? capturedCancellation;

    await tester.pumpWidget(
      inApp(
        ConnectServerView(
          checklistDelay: const Duration(milliseconds: 50),
          prober: _StubProber((_, _, cancellation) {
            capturedCancellation = cancellation;
            return completer.future;
          }),
          onConnected: (_, _) {},
          onBackToDemo: () {},
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'media.home.arpa');
    await tester.tap(find.text('Connect'));
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.text('Reaching the server'), findsOneWidget);
    expect(find.text('Reading what it can do'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(capturedCancellation?.isCancelled, isTrue);
    expect(find.text('Connect'), findsOneWidget);
  });

  final errorCases = <(ServerProbeErrorKind, String?, String)>[
    (ServerProbeErrorKind.unreachable, null, "Can't reach the server"),
    (
      ServerProbeErrorKind.tlsUntrusted,
      null,
      "The server's certificate isn't trusted",
    ),
    (
      ServerProbeErrorKind.localNetworkDenied,
      null,
      "Filmbuster can't use your local network",
    ),
    (
      ServerProbeErrorKind.plainHttpBlocked,
      null,
      'This device blocks plain http',
    ),
    (ServerProbeErrorKind.wrongService, null, "This isn't a Filmbuster server"),
    (
      ServerProbeErrorKind.versionTooOld,
      '1.1.0',
      'Your server needs an update',
    ),
    (
      ServerProbeErrorKind.refusedDevice,
      null,
      'The server refused this device',
    ),
    (ServerProbeErrorKind.offline, null, "You're offline"),
  ];

  for (final (kind, version, expectedTitle) in errorCases) {
    testWidgets('renders "$expectedTitle" and focuses Try again for $kind', (
      tester,
    ) async {
      await tester.pumpWidget(
        inApp(
          ConnectServerView(
            prober: _StubProber(
              (_, _, _) async =>
                  ServerProbeFailure(kind: kind, reportedVersion: version),
            ),
            onConnected: (_, _) {},
            onBackToDemo: () {},
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'https://media.home.arpa');
      await tester.tap(find.text('Connect'));
      await tester.pump();
      await tester.pump();

      expect(find.text(expectedTitle), findsOneWidget);
      if (version != null) {
        expect(find.textContaining(version), findsOneWidget);
      }
      expect(
        focusIsIn(find.widgetWithText(PrimaryButton, 'Try again')),
        isTrue,
      );
    });
  }

  testWidgets('sameOriginMode skips the address field and probes sameOriginUri '
      'automatically', (tester) async {
    final origin = Uri.parse('https://cinema.home.arpa');
    Uri? connected;

    await tester.pumpWidget(
      inApp(
        ConnectServerView(
          sameOriginMode: true,
          sameOriginUri: origin,
          prober: _StubProber(
            (uri, _, _) async => ServerProbeSuccess(
              normalizedUri: uri,
              serverVersion: '1.3.0',
              capabilities: _capabilities,
            ),
          ),
          onConnected: (uri, _) => connected = uri,
          onBackToDemo: () {},
        ),
      ),
    );

    expect(find.byType(AppTextField), findsNothing);
    await tester.pumpAndSettle();
    expect(connected, origin);
  });

  for (final inSheet in [false, true]) {
    testWidgets('fits a narrow phone at double text size '
        '${inSheet ? 'in a sheet' : 'as a page'}', (tester) async {
      await expectFitsCompactPhoneAtDoubleText(
        tester,
        inApp(
          ConnectServerView(
            inSheet: inSheet,
            initialError: const ServerProbeFailure(
              kind: ServerProbeErrorKind.unreachable,
            ),
            prober: _StubProber(
              (_, _, _) async => const ServerProbeFailure(
                kind: ServerProbeErrorKind.unreachable,
              ),
            ),
            onConnected: (_, _) {},
            onBackToDemo: () {},
          ),
        ),
      );
    });
  }

  testWidgets('draws its panel only on a page, not inside a sheet', (
    tester,
  ) async {
    Widget view({required bool inSheet}) => inApp(
      ConnectServerView(
        inSheet: inSheet,
        prober: _StubProber(
          (_, _, _) async =>
              const ServerProbeFailure(kind: ServerProbeErrorKind.unreachable),
        ),
        onConnected: (_, _) {},
        onBackToDemo: () {},
      ),
    );

    await tester.pumpWidget(view(inSheet: false));
    expect(find.byType(GlassSurface), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Connect your server')),
      isSemantics(label: 'Connect your server', isHeader: true),
    );

    await tester.pumpWidget(view(inSheet: true));
    expect(find.byType(GlassSurface), findsNothing);
  });
}
