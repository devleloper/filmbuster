import 'package:equatable/equatable.dart';

import 'content_license.dart';
import 'json_parsing.dart';
import 'playback_session.dart';
import 'player_source.dart';

export 'playback_session.dart' show SourceDelivery, SubtitleTrackModel;

/// How the bytes of a [MovieSource] are delivered (not where they come from).
enum SourceKind { direct, stream }

class MovieSource extends Equatable {
  const MovieSource({
    required this.id,
    required this.providerName,
    required this.kind,
    required this.url,
    required this.quality,
    required this.mimeType,
    required this.license,
    required this.attribution,
    this.sizeBytes,
    this.codecs,
    this.sourcePageUrl,
    this.delivery = SourceDelivery.progressive,
    this.subtitles = const [],
    this.score,
    this.matchScore,
    this.indexer,
    this.seeders,
    this.hdr,
    this.voiceover,
    this.audioTracks,
    this.hasSubtitles,
    this.estimatedBitrateMbps,
  });

  final String id;
  final String providerName;
  final SourceKind kind;

  /// Played verbatim; never rebuilt or rewritten.
  final Uri url;
  final String quality;
  final int? sizeBytes;
  final String mimeType;
  final String? codecs;
  final ContentLicense license;
  final String attribution;
  final Uri? sourcePageUrl;
  final SourceDelivery delivery;
  final List<SubtitleTrackModel> subtitles;

  /// Optional Smart Source Selection metadata populated by the server.
  final double? score;
  final double? matchScore;
  final String? indexer;
  final int? seeders;
  final String? hdr;
  final String? voiceover;
  final int? audioTracks;
  final bool? hasSubtitles;
  final double? estimatedBitrateMbps;

  /// An unknown `kind` or a malformed field throws [FormatException].
  factory MovieSource.fromJson(Map<String, dynamic> json) {
    final kind = _kindFrom(json['kind']);
    if (kind == null) {
      throw FormatException('Unknown source kind: ${json['kind']}');
    }
    final attribution = json['attribution'] as String;
    if (attribution.trim().isEmpty) {
      throw const FormatException('A source needs an attribution');
    }
    final rawDelivery = json['delivery'];
    final delivery = rawDelivery == null
        ? SourceDelivery.progressive
        : SourceDelivery.values.asNameMap()[rawDelivery];
    if (delivery == null) {
      throw FormatException('Unknown source delivery: $rawDelivery');
    }
    final rawSubtitles = json['subtitles'];
    final subtitles = rawSubtitles == null
        ? const <SubtitleTrackModel>[]
        : List<SubtitleTrackModel>.unmodifiable(
            parseJsonList(rawSubtitles, SubtitleTrackModel.fromJson),
          );
    final pageUrl = json['sourcePageUrl'] as String?;
    return MovieSource(
      id: json['id'] as String,
      providerName: json['providerName'] as String,
      kind: kind,
      url: parseAbsoluteUrl(
        json['url'] as String,
        allowHttp: kind == SourceKind.stream,
      ),
      quality: json['quality'] as String,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt(),
      mimeType: json['mimeType'] as String,
      codecs: json['codecs'] as String?,
      license: ContentLicense.fromJson(parseJsonObject(json['license'])),
      attribution: attribution,
      sourcePageUrl: pageUrl == null ? null : parseAbsoluteUrl(pageUrl),
      delivery: delivery,
      subtitles: subtitles,
      score: (json['score'] as num?)?.toDouble(),
      matchScore: (json['matchScore'] as num?)?.toDouble(),
      indexer: json['indexer'] as String?,
      seeders: (json['seeders'] as num?)?.toInt(),
      hdr: json['hdr'] as String?,
      voiceover: json['voiceover'] as String?,
      audioTracks: (json['audioTracks'] as num?)?.toInt(),
      hasSubtitles: json['hasSubtitles'] as bool?,
      estimatedBitrateMbps: (json['estimatedBitrateMbps'] as num?)?.toDouble(),
    );
  }

  /// Named by its quality, and by its provider too when another source
  /// [among] the film's has the same quality.
  PlayerSource toPlayerSource({List<MovieSource> among = const []}) {
    final isAmbiguous = among.any(
      (other) => other.id != id && other.quality == quality,
    );
    return PlayerSource(
      url: url.toString(),
      label: isAmbiguous ? '$quality · $providerName' : quality,
    );
  }

  @override
  List<Object?> get props => [
    id,
    providerName,
    kind,
    url,
    quality,
    sizeBytes,
    mimeType,
    codecs,
    license,
    attribution,
    sourcePageUrl,
    delivery,
    subtitles,
    score,
    matchScore,
    indexer,
    seeders,
    hdr,
    voiceover,
    audioTracks,
    hasSubtitles,
    estimatedBitrateMbps,
  ];
}

/// The sources of one movie, best first.
class MovieSourceList extends Equatable {
  const MovieSourceList({this.results = const [], this.partial = false});

  final List<MovieSource> results;

  /// `true` when a provider failed, so [results] may be incomplete.
  final bool partial;

  /// Sources of a kind this client does not know are skipped, so the server
  /// can add kinds without breaking older clients; any other malformed item
  /// throws.
  factory MovieSourceList.fromJson(Map<String, dynamic> json) {
    final sources = parseJsonList(json['results'], _knownKindOrNull);
    return MovieSourceList(
      results: List.unmodifiable(sources.nonNulls),
      partial: json['partial'] as bool,
    );
  }

  static MovieSource? _knownKindOrNull(Map<String, dynamic> json) =>
      _kindFrom(json['kind']) == null ? null : MovieSource.fromJson(json);

  @override
  List<Object?> get props => [results, partial];
}

SourceKind? _kindFrom(Object? name) => SourceKind.values.asNameMap()[name];
