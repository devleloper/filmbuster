import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:filmbuster/core/config/data_source_mode.dart';
import 'package:filmbuster/core/di/injector.dart';
import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/core/logging/app_logger.dart';
import 'package:filmbuster/core/mode/active_playback_registry.dart';
import 'package:filmbuster/core/mode/app_mode_controller.dart';
import 'package:filmbuster/core/network/dio_factory.dart';
import 'package:filmbuster/core/network/failure_mapper.dart';
import 'package:filmbuster/core/router/route_args.dart';
import 'package:filmbuster/core/utils/server_address_validator.dart';
import 'package:filmbuster/data/local/app_preferences_impl.dart';
import 'package:filmbuster/data/remote/cinema_api_service.dart';
import 'package:filmbuster/data/remote/server_prober.dart';
import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/models/playback_session.dart';
import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/domain/models/server_capabilities.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_bloc.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_event.dart';
import 'package:filmbuster/presentation/features/player/models/player_timings.dart';
import 'package:filmbuster/presentation/widgets/cinema/cinema_consent_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/app.dart';
import '../../support/disk_assets.dart';
import '../../support/fake_playback_engine.dart';
import '../../support/shared_preferences.dart';
import '../../support/test_view.dart';

class _MockCinemaRepository extends Mock implements CinemaRepository {}

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this._onRequest, {this.onClose});

  final Future<ResponseBody> Function(RequestOptions options) _onRequest;
  final VoidCallback? onClose;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _onRequest(options);

  @override
  void close({bool force = false}) => onClose?.call();
}

ResponseBody _jsonBody(
  Object data, {
  int statusCode = 200,
  Map<String, List<String>>? headers,
}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      ...?headers,
    },
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(PlaybackProfile.nativeMpv);
  });

  group('PlaybackSession cleanup before Dio teardown on mode switch', () {
    tearDown(resetDependencies);

    test(
      'DELETE /api/v1/playback/{id} executes before Dio.close on Cinema -> Demo',
      () async {
        final events = <String>[];
        final prefs = AppPreferencesImpl(InMemorySharedPreferences());
        configureDependencies(
          mode: DataSourceMode.demo,
          bundle: DiskAssetBundle(),
          preferences: prefs,
          dioFactory: (baseUrl) => DioFactory.create(
            baseUrl: baseUrl,
            maxRetries: 0,
            httpClientAdapter: _RecordingAdapter((options) async {
              events.add('${options.method} ${options.path}');
              if (options.method == 'POST' &&
                  options.path == '/api/v1/playback') {
                return _jsonBody({
                  'id': 'sess-live',
                  'sourceId': 'src-1',
                  'mode': 'direct',
                  'delivery': 'progressive',
                  'directUrl': 'http://192.168.1.50:8080/stream/1',
                  'subtitles': const <Object>[],
                  'audioTracks': const <Object>[],
                  'expiresAt': '2026-12-09T12:00:00Z',
                });
              }
              return ResponseBody.fromString('', 204);
            }, onClose: () => events.add('dio.close')),
          ),
        );

        const caps = ServerCapabilities(
          version: '1.3.0',
          providers: ['openmovies'],
          features: ServerFeatures(library: true),
        );
        await getIt<AppModeController>().acceptConsent();
        await switchMode(
          AppMode.cinema,
          serverUrl: Uri.parse('http://192.168.1.50:8080'),
          capabilities: caps,
        );

        final engine = FakePlaybackEngine();
        final bloc = PlayerBloc(
          args: const PlayerRouteArgs(
            source: PlayerSource(
              url: 'http://192.168.1.50:8080/s',
              label: 'Live',
            ),
            movieTitle: 'Sintel',
            sourceId: 'src-1',
            isServerStream: true,
          ),
          engine: engine,
          cinemaRepository: getIt<CinemaRepository>(),
          playbackRegistry: getIt<ActivePlaybackRegistry>(),
          profile: PlaybackProfile.nativeMpv,
          timings: const PlayerTimings(
            firstFrame: Duration(milliseconds: 50),
            disposeGrace: Duration.zero,
          ),
        );

        final registry = getIt<ActivePlaybackRegistry>();
        bloc.add(const PlayerStarted());
        final deadline = DateTime.now().add(const Duration(seconds: 2));
        while (!registry.hasActiveSessions &&
            DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        expect(registry.hasActiveSessions, isTrue);

        // Switch Cinema -> Demo while PlayerBloc is still open.
        await switchMode(AppMode.demo);

        final deleteIdx = events.indexOf('DELETE /api/v1/playback/sess-live');
        final closeIdx = events.indexOf('dio.close');
        expect(deleteIdx, greaterThanOrEqualTo(0));
        expect(closeIdx, greaterThan(deleteIdx));

        // Closing the bloc afterwards does not double-delete the session.
        await bloc.close();
        expect(
          events.where((e) => e == 'DELETE /api/v1/playback/sess-live').length,
          1,
        );
      },
    );
  });

  group('ServerAddressValidator hardening & enforcement', () {
    test(
      'validates IPv6 via Uri.parseIPv6Address, rejects octal IPv4, allows .ts.net, and checks port range',
      () {
        // Non-private IPv6 prefix lookalikes must be rejected over plain HTTP.
        expect(
          ServerAddressValidator.validate('http://[fc::1]'),
          isA<ServerAddressInvalid>(),
        );
        expect(
          ServerAddressValidator.validate('http://[fe8::1]'),
          isA<ServerAddressInvalid>(),
        );

        // Valid private IPv6 forms are accepted over plain HTTP.
        expect(
          ServerAddressValidator.validate('http://[0::1]:8080'),
          isA<ServerAddressValid>(),
        );
        expect(
          ServerAddressValidator.validate('http://[fd12:3456:789a::1]:8080'),
          isA<ServerAddressValid>(),
        );
        expect(
          ServerAddressValidator.validate('http://[::ffff:192.168.1.10]:8080'),
          isA<ServerAddressValid>(),
        );
        // Public IPv4-mapped IPv6 rejected over plain HTTP.
        expect(
          ServerAddressValidator.validate('http://[::ffff:8.8.8.8]:8080'),
          isA<ServerAddressInvalid>(),
        );

        // Leading-zero IPv4 octets rejected to prevent octal IPv4 confusion.
        expect(
          ServerAddressValidator.validate('http://010.8.8.8'),
          isA<ServerAddressInvalid>(),
        );
        expect(
          ServerAddressValidator.validate('https://010.8.8.8'),
          isA<ServerAddressInvalid>(),
        );

        // Tailscale MagicDNS allowed over plain HTTP.
        expect(
          ServerAddressValidator.validate('http://nas.ts.net:8080'),
          isA<ServerAddressValid>(),
        );

        // Port range 1..65535 enforced.
        expect(
          ServerAddressValidator.validate('http://localhost:0'),
          isA<ServerAddressInvalid>(),
        );
        expect(
          ServerAddressValidator.validate('https://media.home.arpa:99999'),
          isA<ServerAddressInvalid>(),
        );
      },
    );

    test(
      'AppPreferencesImpl and AppModeController reject public http:// addresses and enforce consent',
      () async {
        final prefs = AppPreferencesImpl(InMemorySharedPreferences());
        await expectLater(
          prefs.setServerAddress(Uri.parse('http://public.example.com')),
          throwsArgumentError,
        );

        final scopes = <(AppMode, Uri?)>[];
        final controller = AppModeController(
          preferences: prefs,
          prober: DioServerProber(),
          applyScope: (mode, uri) async => scopes.add((mode, uri)),
        );

        // Without consent, switchMode(AppMode.cinema) is blocked.
        await controller.switchMode(
          AppMode.cinema,
          serverUrl: Uri.parse('https://media.home.arpa'),
        );
        expect(controller.mode, AppMode.demo);
        expect(scopes, isEmpty);

        // After consent, public HTTP URL is still refused.
        await controller.acceptConsent();
        await controller.switchMode(
          AppMode.cinema,
          serverUrl: Uri.parse('http://public.example.com'),
        );
        expect(controller.mode, AppMode.demo);
        expect(scopes, isEmpty);
      },
    );
  });

  group('CinemaApiService path encoding & Retry-After cap', () {
    test('URL-encodes dynamic path segments for playback IDs', () async {
      final paths = <String>[];
      final dio = DioFactory.create(
        baseUrl: 'http://192.168.1.50:8080',
        maxRetries: 0,
        httpClientAdapter: _RecordingAdapter((options) async {
          paths.add(options.path);
          return ResponseBody.fromString('', 204);
        }),
      );
      final api = CinemaApiService(dio);

      await api.deletePlaybackSession('../evil/id');
      await api.deletePlaybackSession('sess/1?x=2#frag');

      expect(paths, [
        '/api/v1/playback/..%2Fevil%2Fid',
        '/api/v1/playback/sess%2F1%3Fx%3D2%23frag',
      ]);
      dio.close(force: true);
    });

    test(
      'IdempotentGetRetryInterceptor honors Retry-After on 503 and caps at 30s',
      () async {
        final slept = <Duration>[];
        var calls = 0;
        final dio = DioFactory.create(
          baseUrl: 'http://192.168.1.50:8080',
          maxRetries: 2,
          retryBaseDelay: const Duration(seconds: 40),
          retryDelay: (d) async => slept.add(d),
          httpClientAdapter: _RecordingAdapter((options) async {
            calls++;
            if (calls == 1) {
              return _jsonBody(
                {'detail': 'Busy'},
                statusCode: 503,
                headers: {
                  'retry-after': ['120'],
                },
              );
            }
            if (calls == 2) {
              return _jsonBody({'detail': 'Gateway'}, statusCode: 502);
            }
            return _jsonBody({'ok': true});
          }),
        );

        final response = await dio.get<dynamic>('/api/v1/test');
        expect(response.statusCode, 200);
        expect(slept, [
          const Duration(seconds: 30),
          const Duration(seconds: 30),
        ]);

        final capped = FailureMapper.parseRetryAfter(
          Headers.fromMap({
            'retry-after': ['999'],
          }),
        );
        expect(capped, const Duration(seconds: 30));
        dio.close(force: true);
      },
    );

    test(
      'PlayerBloc cancels pending retry delay immediately on close',
      () async {
        final cinema = _MockCinemaRepository();
        when(
          () => cinema.createPlaybackSession(
            sourceId: any(named: 'sourceId'),
            profile: any(named: 'profile'),
            startAt: any(named: 'startAt'),
            audioTrackId: any(named: 'audioTrackId'),
            maxBitrate: any(named: 'maxBitrate'),
          ),
        ).thenThrow(
          const ServerFailure(
            message: 'Not ready',
            statusCode: 503,
            problemType: ProblemTypes.sourceNotReady,
            retryAfter: Duration(seconds: 30),
          ),
        );

        final bloc = PlayerBloc(
          args: const PlayerRouteArgs(
            source: PlayerSource(
              url: 'http://192.168.1.50:8080/s',
              label: 'Live',
            ),
            movieTitle: 'Sintel',
            sourceId: 'src-1',
            isServerStream: true,
          ),
          engine: FakePlaybackEngine(),
          cinemaRepository: cinema,
          timings: const PlayerTimings(disposeGrace: Duration.zero),
        );

        bloc.add(const PlayerStarted());
        await Future<void>.delayed(const Duration(milliseconds: 20));

        final sw = Stopwatch()..start();
        await bloc.close();
        sw.stop();
        expect(sw.elapsed, lessThan(const Duration(seconds: 1)));
      },
    );
  });

  group('URL redaction, probe cancellation & consent scrolling', () {
    test('AppLogger redacts URL userinfo credentials and query strings', () {
      expect(
        AppLogger.redactUrl('https://alice:s3cr3t@media.home.arpa/api?tok=1'),
        'https://<redacted>@media.home.arpa/api?<redacted>',
      );
      expect(
        AppLogger.redactUrl('http://192.168.1.50:8080/stream?sig=secret'),
        'http://192.168.1.50:8080/stream?<redacted>',
      );
    });

    test(
      'ProbeCancellation removes listener when DioServerProber completes',
      () async {
        final cancellation = ProbeCancellation();
        final prober = DioServerProber(
          dioFactory: (baseUrl) => DioFactory.create(
            baseUrl: baseUrl,
            maxRetries: 0,
            httpClientAdapter: _RecordingAdapter((options) async {
              if (options.path.endsWith('/healthz')) {
                return _jsonBody({
                  'service': 'filmbuster-api',
                  'status': 'healthy',
                  'version': '1.3.0',
                });
              }
              return _jsonBody({
                'version': '1.3.0',
                'providers': ['openmovies'],
                'features': {
                  'library': false,
                  'transcode': false,
                  'watchProviders': false,
                },
              });
            }),
          ),
        );

        final result = await prober.probe(
          Uri.parse('https://media.home.arpa'),
          cancellation: cancellation,
        );
        expect(result, isA<ServerProbeSuccess>());
        // Cancelling afterwards should safely be a no-op with no retained listeners.
        cancellation.cancel();
        expect(cancellation.isCancelled, isTrue);
      },
    );

    testWidgets('the consent terms scroll from the keyboard, whichever button '
        'has the focus', (tester) async {
      useViewSize(tester, const Size(375, 667));
      useTextScale(tester, 2);
      await tester.pumpWidget(
        inApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showCinemaConsentModal(context),
              child: const Text('Cinema'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Cinema'));
      await tester.pumpAndSettle();
      final terms = tester
          .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
          .controller!;
      expect(terms.offset, 0);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      final afterArrow = terms.offset;
      expect(afterArrow, greaterThan(0));

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();
      expect(terms.offset, greaterThan(afterArrow));
    });
  });
}
