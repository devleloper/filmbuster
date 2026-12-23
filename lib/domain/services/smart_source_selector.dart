import '../models/movie_source.dart';

/// Deterministic client-side Smart Source Selection helper.
///
/// Honors backend-computed [MovieSource.score] when available and falls back
/// to lightweight local heuristics (resolution, codec, delivery readiness) so
/// every source list stays ordered best-first with safe fallback traversal.
final class SmartSourceSelector {
  const SmartSourceSelector._();

  /// Returns a new list ordered best-first without dropping any candidate.
  static List<MovieSource> rank(List<MovieSource> sources) {
    if (sources.length <= 1) return List<MovieSource>.unmodifiable(sources);
    final indexed = <(int, MovieSource, double)>[
      for (var i = 0; i < sources.length; i++)
        (i, sources[i], _effectiveScore(sources[i])),
    ];
    indexed.sort((a, b) {
      final byScore = b.$3.compareTo(a.$3);
      if (byScore != 0) return byScore;
      final bySeeds = (b.$2.seeders ?? 0).compareTo(a.$2.seeders ?? 0);
      if (bySeeds != 0) return bySeeds;
      return a.$1.compareTo(b.$1);
    });
    return List<MovieSource>.unmodifiable([
      for (final entry in indexed) entry.$2,
    ]);
  }

  /// Selects the manually chosen [preferredId] when available, otherwise picks
  /// the highest-ranked candidate not in [excludedIds].
  static MovieSource? selectBest(
    List<MovieSource> sources, {
    String? preferredId,
    Set<String> excludedIds = const {},
  }) {
    final ranked = rank(sources);
    if (preferredId != null) {
      for (final source in ranked) {
        if (source.id == preferredId && !excludedIds.contains(source.id)) {
          return source;
        }
      }
    }
    for (final source in ranked) {
      if (!excludedIds.contains(source.id)) return source;
    }
    return null;
  }

  /// Returns the ordered fallback queue after [activeId], skipping any IDs in
  /// [failedIds].
  static List<MovieSource> fallbackQueue(
    List<MovieSource> sources, {
    required String activeId,
    Set<String> failedIds = const {},
  }) {
    final ranked = rank(sources);
    return List<MovieSource>.unmodifiable([
      for (final source in ranked)
        if (source.id != activeId && !failedIds.contains(source.id)) source,
    ]);
  }

  /// Formats a concise one-line metadata summary for source selection rows.
  static String? metadataSummary(MovieSource source) {
    final parts = <String>[];
    if (source.indexer != null && source.indexer!.trim().isNotEmpty) {
      parts.add(source.indexer!.trim());
    }
    if (source.seeders != null) {
      parts.add('${source.seeders} S');
    }
    if (source.hdr != null && source.hdr!.trim().isNotEmpty) {
      parts.add(source.hdr!.trim());
    }
    if (source.codecs != null && source.codecs!.trim().isNotEmpty) {
      parts.add(source.codecs!.trim());
    }
    if (source.voiceover != null && source.voiceover!.trim().isNotEmpty) {
      parts.add(source.voiceover!.trim());
    }
    if (source.hasSubtitles == true) {
      parts.add('Sub');
    }
    if (source.estimatedBitrateMbps != null &&
        source.estimatedBitrateMbps! > 0) {
      parts.add('${source.estimatedBitrateMbps!.toStringAsFixed(1)} Mbps');
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static final RegExp _heightRe = RegExp(
    r'(\d{3,4})\s*[pi]',
    caseSensitive: false,
  );

  static double _effectiveScore(MovieSource source) {
    final serverScore = source.score;
    if (serverScore != null && serverScore >= 0) return serverScore;
    final quality = source.quality.toUpperCase();
    var score = 0.0;
    if (quality.contains('4K') || quality.contains('UHD')) {
      score += 40;
    } else {
      final match = _heightRe.firstMatch(quality);
      final height = match == null ? 0 : int.tryParse(match.group(1)!) ?? 0;
      if (height >= 2000) {
        score += 40;
      } else if (height >= 1000) {
        score += 32;
      } else if (height > 0) {
        // Monotonic scaling for non-standard cinema heights (e.g. 818p > 720p > 480p).
        score += (height / 1080.0) * 30.0;
      }
    }
    if (source.kind == SourceKind.direct) {
      score += 15; // instant start without server transcoding
    }
    final codecs = (source.codecs ?? '').toUpperCase();
    if (codecs.contains('HEVC') ||
        codecs.contains('H265') ||
        codecs.contains('H.265')) {
      score += 6;
    } else if (codecs.contains('AVC') ||
        codecs.contains('H264') ||
        codecs.contains('H.264')) {
      score += 4;
    }
    if (source.hasSubtitles == true || source.subtitles.isNotEmpty) {
      score += 3;
    }
    return score;
  }
}
