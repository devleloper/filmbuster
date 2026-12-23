import 'package:filmbuster/domain/models/content_license.dart';
import 'package:filmbuster/domain/models/movie_source.dart';
import 'package:filmbuster/domain/services/smart_source_selector.dart';
import 'package:flutter_test/flutter_test.dart';

MovieSource _source({
  required String id,
  required String quality,
  SourceKind kind = SourceKind.stream,
  double? score,
  int? seeders,
  String? indexer,
  String? hdr,
  String? codecs,
  String? voiceover,
  bool? hasSubtitles,
  double? estimatedBitrateMbps,
}) => MovieSource(
  id: id,
  providerName: 'MediaServer',
  kind: kind,
  url: Uri.parse('https://example.com/api/v1/stream/$id'),
  quality: quality,
  mimeType: 'application/vnd.apple.mpegurl',
  codecs: codecs,
  license: const ContentLicense(
    spdxId: 'LicenseRef-PublicDomain',
    name: 'Public Domain',
  ),
  attribution: 'Provided by MediaServer',
  score: score,
  seeders: seeders,
  indexer: indexer,
  hdr: hdr,
  voiceover: voiceover,
  hasSubtitles: hasSubtitles,
  estimatedBitrateMbps: estimatedBitrateMbps,
);

void main() {
  test('SmartSourceSelector ranks by server score and handles fallback', () {
    final low = _source(
      id: 'server.low',
      quality: '720p',
      score: 42,
      seeders: 10,
    );
    final best = _source(
      id: 'server.best',
      quality: '2160p Dolby Vision',
      score: 89.5,
      seeders: 120,
      indexer: 'CatalogA',
      hdr: 'Dolby Vision',
      codecs: 'HEVC',
      voiceover: 'Dub',
      hasSubtitles: true,
      estimatedBitrateMbps: 24.3,
    );
    final mid = _source(
      id: 'server.mid',
      quality: '1080p',
      score: 71,
      seeders: 60,
    );

    final ranked = SmartSourceSelector.rank([low, mid, best]);
    expect(ranked.map((s) => s.id).toList(), [
      'server.best',
      'server.mid',
      'server.low',
    ]);

    // Auto selection picks best.
    expect(SmartSourceSelector.selectBest(ranked)?.id, 'server.best');
    // Manual override picks requested source.
    expect(
      SmartSourceSelector.selectBest(ranked, preferredId: 'server.mid')?.id,
      'server.mid',
    );
    // Fallback excludes failed active source.
    expect(
      SmartSourceSelector.selectBest(
        ranked,
        excludedIds: const {'server.best'},
      )?.id,
      'server.mid',
    );
    expect(
      SmartSourceSelector.fallbackQueue(
        ranked,
        activeId: 'server.best',
        failedIds: const {'server.mid'},
      ).map((s) => s.id),
      ['server.low'],
    );

    expect(
      SmartSourceSelector.metadataSummary(best),
      'CatalogA · 120 S · Dolby Vision · HEVC · Dub · Sub · 24.3 Mbps',
    );
  });

  test('MovieSource parses optional smart-selection JSON fields', () {
    final src = MovieSource.fromJson(const {
      'id': 'server.p_1234',
      'providerName': 'MediaServer',
      'kind': 'stream',
      'url': 'http://127.0.0.1:8080/api/v1/stream/server.p_1234',
      'delivery': 'hls',
      'quality': '1080p HDR10',
      'sizeBytes': 10737418240,
      'mimeType': 'application/vnd.apple.mpegurl',
      'codecs': 'HEVC',
      'license': {
        'spdxId': 'LicenseRef-PublicDomain',
        'name': 'Permitted distribution (library)',
        'url': null,
      },
      'attribution': 'Provided by CatalogB (MediaServer)',
      'sourcePageUrl': null,
      'score': 84.2,
      'matchScore': 0.96,
      'indexer': 'CatalogB',
      'seeders': 88,
      'hdr': 'HDR10',
      'voiceover': 'Dub',
      'audioTracks': 2,
      'hasSubtitles': true,
      'estimatedBitrateMbps': 11.5,
    });

    expect(src.score, 84.2);
    expect(src.matchScore, 0.96);
    expect(src.indexer, 'CatalogB');
    expect(src.seeders, 88);
    expect(src.hdr, 'HDR10');
    expect(src.voiceover, 'Dub');
    expect(src.audioTracks, 2);
    expect(src.hasSubtitles, isTrue);
    expect(src.estimatedBitrateMbps, 11.5);
  });
}
