import 'package:dio/dio.dart';
import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/core/network/failure_mapper.dart';
import 'package:filmbuster/data/local/bundled_catalog.dart';
import 'package:filmbuster/domain/models/movie_source.dart';
import 'package:filmbuster/domain/models/playback_session.dart';
import 'package:filmbuster/domain/models/server_capabilities.dart';
import 'package:filmbuster/domain/models/watch_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/disk_assets.dart';

void main() {
  group('Bundled demo catalog contract', () {
    test(
      'parses cleanly with valid HTTPS stream URLs, SPDX IDs, and attributions',
      () async {
        final catalog = BundledCatalog(DiskAssetBundle().loadString);
        final openMovies = await catalog.getAll();

        expect(openMovies, isNotEmpty);
        for (final movie in openMovies) {
          expect(movie.title.trim(), isNotEmpty);
          expect(movie.license.spdxId.trim(), isNotEmpty);
          expect(movie.license.name.trim(), isNotEmpty);
          expect(movie.attribution.trim(), isNotEmpty);

          final sourceList = await catalog.getSources(movie.tmdbId);
          expect(sourceList.results, isNotEmpty);
          for (final source in sourceList.results) {
            expect(source.url.scheme, 'https');
            expect(source.url.host, isNotEmpty);
            expect(source.license.spdxId.trim(), isNotEmpty);
            expect(source.attribution.trim(), isNotEmpty);
            expect(source.mimeType, startsWith('video/'));
          }
        }
      },
    );
  });

  group('API 1.3.0 payload fixtures', () {
    test(
      'ServerCapabilities parses valid JSON, ignores unknown keys, and enforces required fields',
      () {
        final caps = ServerCapabilities.fromJson(const {
          'version': '1.3.0',
          'providers': ['openmovies', 'library'],
          'features': {
            'library': true,
            'transcode': true,
            'watchProviders': true,
            'futureFlag': true,
          },
          'extraTopLevelKey': {'nested': 123},
        });

        expect(caps.version, '1.3.0');
        expect(caps.providers, ['openmovies', 'library']);
        expect(caps.features.library, isTrue);
        expect(caps.features.transcode, isTrue);
        expect(caps.features.watchProviders, isTrue);

        expect(
          () => ServerCapabilities.fromJson(const {'version': '1.3.0'}),
          throwsA(anyOf(isA<TypeError>(), isA<FormatException>())),
        );
      },
    );

    test(
      'MovieSourceList parses direct, stream/hls, and subtitles; skips unknown kinds; rejects empty attribution',
      () {
        final list = MovieSourceList.fromJson(const {
          'partial': false,
          'results': [
            {
              'id': 'src-direct',
              'providerName': 'Open movies',
              'kind': 'direct',
              'delivery': 'progressive',
              'url': 'https://cdn.example.com/sintel.mp4',
              'quality': '1080p',
              'sizeBytes': 104857600,
              'mimeType': 'video/mp4',
              'codecs': 'avc1.640028, mp4a.40.2',
              'license': {
                'spdxId': 'CC-BY-3.0',
                'name': 'CC BY 3.0',
                'url': 'https://creativecommons.org/licenses/by/3.0/',
              },
              'attribution': '© Blender Foundation',
              'sourcePageUrl': 'https://studio.blender.org/films/sintel/',
              'subtitles': [
                {
                  'id': 'sub-en',
                  'lang': 'en',
                  'label': 'English',
                  'format': 'webvtt',
                  'url': 'https://cdn.example.com/sintel-en.vtt',
                  'burnInRequired': false,
                },
              ],
            },
            {
              'id': 'src-stream',
              'providerName': 'Library',
              'kind': 'stream',
              'delivery': 'hls',
              'url': 'http://192.168.1.50:8080/api/v1/stream/src-stream',
              'quality': '1080p',
              'mimeType': 'application/vnd.apple.mpegurl',
              'license': {'spdxId': 'NONE', 'name': 'Personal library'},
              'attribution': 'Personal library',
            },
            {
              'id': 'src-future',
              'providerName': 'Future',
              'kind': 'p2p-experimental',
              'url': 'https://cdn.example.com/future.mp4',
              'quality': '4K',
              'mimeType': 'video/mp4',
              'license': {'spdxId': 'CC0-1.0', 'name': 'CC0'},
              'attribution': 'Future',
            },
          ],
        });

        expect(list.partial, isFalse);
        expect(list.results, hasLength(2));
        expect(list.results[0].kind, SourceKind.direct);
        expect(list.results[0].delivery, SourceDelivery.progressive);
        expect(list.results[0].subtitles.single.format, SubtitleFormat.webvtt);
        expect(list.results[1].kind, SourceKind.stream);
        expect(list.results[1].delivery, SourceDelivery.hls);

        expect(
          () => MovieSource.fromJson(const {
            'id': 'bad',
            'providerName': 'Test',
            'kind': 'direct',
            'url': 'https://cdn.example.com/bad.mp4',
            'quality': '720p',
            'mimeType': 'video/mp4',
            'license': {'spdxId': 'CC0-1.0', 'name': 'CC0'},
            'attribution': '   ',
          }),
          throwsFormatException,
        );
      },
    );

    test(
      'WatchProviderResult parses all offer groups and required attribution',
      () {
        final result = WatchProviderResult.fromJson(const {
          'tmdbId': 550,
          'region': 'US',
          'availableRegions': ['US', 'DE', 'GB'],
          'link': 'https://www.themoviedb.org/movie/550/watch?locale=US',
          'attribution': 'Availability data by JustWatch',
          'stream': [
            {'providerId': 8, 'name': 'StreamFlix', 'logoPath': '/logo1.png'},
          ],
          'free': [
            {'providerId': 9, 'name': 'FreeView', 'logoPath': null},
          ],
          'ads': [],
          'rent': [
            {'providerId': 2, 'name': 'Apple TV', 'logoPath': '/logo2.png'},
          ],
          'buy': [
            {'providerId': 3, 'name': 'Google Play', 'logoPath': '/logo3.png'},
          ],
        });

        expect(result.tmdbId, 550);
        expect(result.region, 'US');
        expect(result.availableRegions, ['US', 'DE', 'GB']);
        expect(result.stream.single.name, 'StreamFlix');
        expect(result.free.single.name, 'FreeView');
        expect(result.ads, isEmpty);
        expect(result.rent.single.providerId, 2);
        expect(result.buy.single.providerId, 3);
        expect(result.attribution, 'Availability data by JustWatch');

        expect(
          () => WatchProviderResult.fromJson(const {
            'tmdbId': 550,
            'region': 'US',
            'availableRegions': 'not-a-list',
            'attribution': 'JustWatch',
          }),
          throwsFormatException,
        );
      },
    );

    test(
      'PlaybackSession parses signed stream URLs, audio tracks, and subtitles',
      () {
        final session = PlaybackSession.fromJson(const {
          'id': 'sess-abc',
          'sourceId': 'src-1',
          'mode': 'remux',
          'delivery': 'hls',
          'hlsUrl':
              'http://192.168.1.50:8080/api/v1/playback/sess-abc/index.m3u8?sig=xyz',
          'durationSeconds': 888.5,
          'expiresAt': '2026-12-09T12:00:00Z',
          'audioTracks': [
            {
              'id': 'a0',
              'lang': 'en',
              'label': 'English 5.1',
              'channels': 6,
              'codec': 'aac',
            },
          ],
          'subtitles': [
            {
              'id': 's0',
              'lang': 'ru',
              'label': 'Русский',
              'format': 'webvtt',
              'url':
                  'http://192.168.1.50:8080/api/v1/playback/sess-abc/sub-ru.vtt',
              'burnInRequired': false,
            },
          ],
        });

        expect(session.id, 'sess-abc');
        expect(session.mode, PlaybackMode.remux);
        expect(session.delivery, SourceDelivery.hls);
        expect(session.primaryUrl, session.hlsUrl);
        expect(session.duration, const Duration(milliseconds: 888500));
        expect(session.audioTracks.single.channels, 6);
        expect(session.subtitles.single.lang, 'ru');

        expect(
          PlaybackSession(
            id: 'zero',
            sourceId: 'src-1',
            mode: PlaybackMode.direct,
            delivery: SourceDelivery.progressive,
            durationSeconds: 0,
            expiresAt: DateTime.utc(2026, 12, 9),
          ).duration,
          isNull,
        );
        expect(
          PlaybackSession(
            id: 'inf',
            sourceId: 'src-1',
            mode: PlaybackMode.direct,
            delivery: SourceDelivery.progressive,
            durationSeconds: double.infinity,
            expiresAt: DateTime.utc(2026, 12, 9),
          ).duration,
          isNull,
        );

        expect(
          () => PlaybackSession.fromJson(const {
            'id': 'bad',
            'sourceId': 'src-1',
            'mode': 'unknown-mode',
            'delivery': 'hls',
            'expiresAt': '2026-12-09T12:00:00Z',
          }),
          throwsFormatException,
        );
      },
    );

    test(
      'RFC 9457 ProblemDetails maps problem types, details, and Retry-After',
      () {
        DioException problemError(
          int status,
          String slug,
          String detail, {
          Map<String, List<String>>? headers,
        }) {
          final req = RequestOptions(path: '/api/v1/test');
          return DioException.badResponse(
            statusCode: status,
            requestOptions: req,
            response: Response<Map<String, Object?>>(
              requestOptions: req,
              statusCode: status,
              headers: Headers.fromMap(headers ?? const {}),
              data: {
                'type': 'urn:filmbuster:problem:$slug',
                'title': 'Problem',
                'status': status,
                'detail': detail,
              },
            ),
          );
        }

        final expired = FailureMapper.fromDio(
          problemError(
            403,
            ProblemTypes.sourceLinkExpired,
            'Signed link expired.',
          ),
        );
        expect(expired, isA<ForbiddenFailure>());
        expect(expired.problemType, ProblemTypes.sourceLinkExpired);
        expect(expired.message, 'Signed link expired.');

        final notReady = FailureMapper.fromDio(
          problemError(
            503,
            ProblemTypes.sourceNotReady,
            'Preparing stream.',
            headers: {
              'retry-after': ['3'],
            },
          ),
        );
        expect(notReady, isA<ServerFailure>());
        expect(notReady.problemType, ProblemTypes.sourceNotReady);
        expect(notReady.retryAfter, const Duration(seconds: 3));
      },
    );
  });
}
