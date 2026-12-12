import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/core/network/dio_factory.dart';
import 'package:filmbuster/data/remote/cinema_api_service.dart';
import 'package:filmbuster/data/remote/server_prober.dart';
import 'package:filmbuster/data/repositories/cinema_repository_impl.dart';
import 'package:filmbuster/domain/models/movie_source.dart';
import 'package:filmbuster/domain/models/playback_session.dart';
import 'package:filmbuster/domain/models/server_capabilities.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _RouteAdapter implements HttpClientAdapter {
  _RouteAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object? body, {int statusCode = 200}) =>
    ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

const _capabilitiesJson = {
  'version': '1.3.0',
  'providers': ['openmovies', 'publicdomain', 'library'],
  'features': {'library': true, 'transcode': true, 'watchProviders': true},
};

const _healthJson = {
  'status': 'healthy',
  'service': 'filmbuster-api',
  'version': '1.3.0',
  'timestamp': '2026-12-01T12:00:00Z',
};

void main() {
  group('MovieSource 1.3.0 parsing', () {
    test('parses optional delivery and subtitles', () {
      final source = MovieSource.fromJson(const {
        'id': 'library.bbb',
        'provider': 'library',
        'providerName': 'Library',
        'kind': 'stream',
        'url': 'http://media.home.arpa:8080/api/v1/stream/library.bbb',
        'quality': '1080p',
        'sizeBytes': 104857600,
        'mimeType': 'application/vnd.apple.mpegurl',
        'delivery': 'hls',
        'subtitles': [
          {
            'id': 'sub_0',
            'lang': 'en',
            'label': 'English',
            'format': 'webvtt',
            'url': 'http://media.home.arpa:8080/api/v1/playback/s1/sub_0.vtt',
            'burnInRequired': false,
          },
        ],
        'codecs': 'avc1.640028, mp4a.40.2',
        'license': {
          'spdxId': 'LicenseRef-PersonalLibrary',
          'name': 'Personal library',
          'url': null,
        },
        'attribution': 'Local media library',
        'sourcePageUrl': null,
      });

      expect(source.delivery, SourceDelivery.hls);
      expect(source.sizeBytes, 104857600);
      expect(source.subtitles, hasLength(1));
      expect(source.subtitles.first.format, SubtitleFormat.webvtt);
      expect(source.subtitles.first.lang, 'en');
    });

    test(
      'defaults delivery to progressive and subtitles to empty when omitted',
      () {
        final source = MovieSource.fromJson(const {
          'id': 'openmovies.sintel-818p',
          'provider': 'openmovies',
          'providerName': 'Open movies',
          'kind': 'direct',
          'url': 'https://video.blender.org/sintel.mp4',
          'quality': '818p',
          'sizeBytes': null,
          'mimeType': 'video/mp4',
          'codecs': null,
          'license': {
            'spdxId': 'CC-BY-3.0',
            'name': 'CC BY 3.0',
            'url': 'https://creativecommons.org/licenses/by/3.0/',
          },
          'attribution': 'Blender Foundation',
          'sourcePageUrl': null,
        });

        expect(source.delivery, SourceDelivery.progressive);
        expect(source.subtitles, isEmpty);
      },
    );
  });

  group('CinemaRepositoryImpl', () {
    late _RouteAdapter adapter;
    late CinemaRepositoryImpl repository;

    setUp(() {
      adapter = _RouteAdapter((options) async {
        final path = options.path;
        if (path == '/api/v1/capabilities') return _json(_capabilitiesJson);
        if (path == '/api/v1/movies/45745/watch-providers') {
          return _json({
            'tmdbId': 45745,
            'region': 'DE',
            'availableRegions': ['DE', 'US'],
            'link': 'https://www.themoviedb.org/movie/45745/watch',
            'attribution': 'Availability data by JustWatch',
            'stream': [
              {'providerId': 8, 'name': 'Netflix', 'logoPath': '/netflix.jpg'},
            ],
            'free': [],
            'ads': [],
            'rent': [],
            'buy': [],
          });
        }
        if (path == '/api/v1/playback' && options.method == 'POST') {
          return _json({
            'id': 'sess_12345678',
            'sourceId': 'library.bbb',
            'mode': 'remux',
            'delivery': 'hls',
            'directUrl': null,
            'hlsUrl':
                'http://media.home.arpa:8080/api/v1/playback/sess_12345678/master.m3u8?sig=abcdef1234567890',
            'durationSeconds': 596.5,
            'subtitles': [
              {
                'id': 'sub_0',
                'lang': 'en',
                'label': 'English',
                'format': 'webvtt',
                'url':
                    'http://media.home.arpa:8080/api/v1/playback/sess_12345678/sub_0.vtt?sig=abcdef1234567890',
                'burnInRequired': false,
              },
            ],
            'audioTracks': [
              {
                'id': 'aud_0',
                'lang': 'en',
                'label': 'English 5.1',
                'channels': 6,
                'codec': 'aac',
                'hlsUrl': null,
              },
            ],
            'expiresAt': '2026-12-01T14:00:00Z',
          });
        }
        if (path == '/api/v1/playback/sess_12345678' &&
            options.method == 'DELETE') {
          return _json(null, statusCode: 204);
        }
        return _json({
          'type': 'urn:filmbuster:problem:not-found',
          'detail': 'Not found',
        }, statusCode: 404);
      });

      final dio = DioFactory.create(
        baseUrl: 'http://media.home.arpa:8080',
        maxRetries: 0,
        httpClientAdapter: adapter,
      );
      repository = CinemaRepositoryImpl(
        CinemaApiService(dio),
        DioServerProber(dioFactory: (_) => dio),
      );
    });

    test(
      'parses capabilities, watch providers, and playback sessions against OpenAPI 1.3.0',
      () async {
        final caps = await repository.getCapabilities();
        expect(caps.version, '1.3.0');
        expect(caps.features.library, isTrue);
        expect(caps.features.transcode, isTrue);
        expect(caps.features.watchProviders, isTrue);
        expect(
          caps.describeFeatures(),
          'Open movies · Public domain · Library',
        );

        final providers = await repository.getWatchProviders(
          45745,
          region: 'DE',
        );
        expect(providers.region, 'DE');
        expect(providers.stream.single.name, 'Netflix');
        expect(providers.attribution, 'Availability data by JustWatch');

        final session = await repository.createPlaybackSession(
          sourceId: 'library.bbb',
          profile: PlaybackProfile.webSafari,
          startAt: 42.0,
        );
        expect(session.id, 'sess_12345678');
        expect(session.mode, PlaybackMode.remux);
        expect(session.delivery, SourceDelivery.hls);
        expect(session.primaryUrl, session.hlsUrl);
        expect(session.audioTracks.single.channels, 6);
        await repository.deletePlaybackSession(session.id);
      },
    );

    test(
      'maps RFC 9457 source-not-ready and private-network errors to typed AppFailures',
      () async {
        final errorAdapter = _RouteAdapter((options) async {
          if (options.method == 'POST') {
            return _json({
              'type': 'urn:filmbuster:problem:source-not-ready',
              'title': 'Service Unavailable',
              'status': 503,
              'detail': 'Source is not ready yet.',
              'requestId': 'req-1',
            }, statusCode: 503);
          }
          return _json({
            'type': 'urn:filmbuster:problem:private-network-required',
            'title': 'Forbidden',
            'status': 403,
            'detail': 'Private network required.',
            'requestId': 'req-2',
          }, statusCode: 403);
        });
        final dio = DioFactory.create(
          baseUrl: 'https://media.home.arpa',
          maxRetries: 0,
          httpClientAdapter: errorAdapter,
        );
        final repo = CinemaRepositoryImpl(
          CinemaApiService(dio),
          DioServerProber(dioFactory: (_) => dio),
        );

        await expectLater(
          () => repo.createPlaybackSession(
            sourceId: 'library.bbb',
            profile: PlaybackProfile.nativeMpv,
          ),
          throwsA(
            isA<ServerFailure>()
                .having(
                  (f) => f.problemType,
                  'problemType',
                  ProblemTypes.sourceNotReady,
                )
                .having((f) => f.statusCode, 'statusCode', 503),
          ),
        );
        await expectLater(
          repo.getCapabilities,
          throwsA(
            isA<ForbiddenFailure>().having(
              (f) => f.problemType,
              'problemType',
              ProblemTypes.privateNetworkRequired,
            ),
          ),
        );
      },
    );
  });

  group('DioServerProber', () {
    DioServerProber proberWith(_RouteAdapter adapter) => DioServerProber(
      dioFactory: (baseUrl) => DioFactory.create(
        baseUrl: baseUrl,
        maxRetries: 0,
        httpClientAdapter: adapter,
      ),
    );

    test('probes /healthz then /capabilities and reports progress', () async {
      final steps = <(ServerProbeStep, bool)>[];
      final prober = proberWith(
        _RouteAdapter((options) async {
          if (options.path == '/api/v1/healthz') return _json(_healthJson);
          if (options.path == '/api/v1/capabilities') {
            return _json(_capabilitiesJson);
          }
          return _json(null, statusCode: 404);
        }),
      );

      final uri = Uri.parse('https://media.home.arpa');
      final result = await prober.probe(
        uri,
        onStep: (step, done) => steps.add((step, done)),
      );

      expect(
        result,
        ServerProbeSuccess(
          normalizedUri: uri,
          serverVersion: '1.3.0',
          capabilities: ServerCapabilities.fromJson(
            Map<String, dynamic>.from(_capabilitiesJson),
          ),
        ),
      );
      expect(steps, const [
        (ServerProbeStep.health, false),
        (ServerProbeStep.health, true),
        (ServerProbeStep.capabilities, false),
        (ServerProbeStep.capabilities, true),
      ]);
    });

    test('flags contract versions below 1.2.0 as versionTooOld', () async {
      final prober = proberWith(
        _RouteAdapter(
          (_) async => _json({
            'status': 'healthy',
            'service': 'filmbuster-api',
            'version': '1.1.0',
            'timestamp': '2026-12-01T12:00:00Z',
          }),
        ),
      );

      final result = await prober.probe(Uri.parse('https://media.home.arpa'));
      expect(
        result,
        const ServerProbeFailure(
          kind: ServerProbeErrorKind.versionTooOld,
          reportedVersion: '1.1.0',
        ),
      );
    });

    test(
      'classifies wrong service, 403, TLS error, and cancellation',
      () async {
        final wrongService = proberWith(
          _RouteAdapter((_) async => _json({'hello': 'world'})),
        );
        expect(
          await wrongService.probe(Uri.parse('https://media.home.arpa')),
          const ServerProbeFailure(kind: ServerProbeErrorKind.wrongService),
        );

        final refused = proberWith(
          _RouteAdapter((_) async => _json({}, statusCode: 403)),
        );
        expect(
          await refused.probe(Uri.parse('https://media.home.arpa')),
          const ServerProbeFailure(kind: ServerProbeErrorKind.refusedDevice),
        );

        final tls = proberWith(
          _RouteAdapter((options) async {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.badCertificate,
            );
          }),
        );
        expect(
          await tls.probe(Uri.parse('https://media.home.arpa')),
          const ServerProbeFailure(kind: ServerProbeErrorKind.tlsUntrusted),
        );

        final cancellation = ProbeCancellation()..cancel();
        expect(
          await wrongService.probe(
            Uri.parse('https://media.home.arpa'),
            cancellation: cancellation,
          ),
          const ServerProbeFailure(kind: ServerProbeErrorKind.cancelled),
        );
      },
    );
  });
}
