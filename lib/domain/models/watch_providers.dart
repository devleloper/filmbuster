import 'package:equatable/equatable.dart';

import 'json_parsing.dart';

/// One streaming, rental, or purchase provider in a [WatchProviderResult].
class WatchProviderEntry extends Equatable {
  const WatchProviderEntry({
    required this.providerId,
    required this.name,
    this.logoPath,
    this.url,
  });

  final int providerId;
  final String name;
  final String? logoPath;
  final Uri? url;

  factory WatchProviderEntry.fromJson(Map<String, dynamic> json) {
    final rawUrl = json['url'] as String?;
    return WatchProviderEntry(
      providerId: (json['providerId'] as num).toInt(),
      name: json['name'] as String,
      logoPath: json['logoPath'] as String?,
      url: rawUrl == null || rawUrl.isEmpty ? null : parseAbsoluteUrl(rawUrl),
    );
  }

  @override
  List<Object?> get props => [providerId, name, logoPath, url];
}

/// Legal watch-provider availability for one movie in a region.
class WatchProviderResult extends Equatable {
  const WatchProviderResult({
    required this.tmdbId,
    required this.region,
    this.availableRegions = const [],
    this.link,
    required this.attribution,
    this.stream = const [],
    this.free = const [],
    this.ads = const [],
    this.rent = const [],
    this.buy = const [],
  });

  final int tmdbId;
  final String region;
  final List<String> availableRegions;
  final Uri? link;
  final String attribution;
  final List<WatchProviderEntry> stream;
  final List<WatchProviderEntry> free;
  final List<WatchProviderEntry> ads;
  final List<WatchProviderEntry> rent;
  final List<WatchProviderEntry> buy;

  bool get isEmpty =>
      stream.isEmpty &&
      free.isEmpty &&
      ads.isEmpty &&
      rent.isEmpty &&
      buy.isEmpty;

  factory WatchProviderResult.fromJson(Map<String, dynamic> json) {
    final rawRegions = json['availableRegions'];
    if (rawRegions is! List) {
      throw FormatException(
        'Expected availableRegions array but got ${rawRegions.runtimeType}',
      );
    }
    final rawLink = json['link'] as String?;
    return WatchProviderResult(
      tmdbId: (json['tmdbId'] as num).toInt(),
      region: json['region'] as String,
      availableRegions: List<String>.unmodifiable(rawRegions.cast<String>()),
      link: rawLink == null ? null : parseAbsoluteUrl(rawLink),
      attribution: json['attribution'] as String,
      stream: List.unmodifiable(
        parseJsonList(json['stream'], WatchProviderEntry.fromJson),
      ),
      free: List.unmodifiable(
        parseJsonList(json['free'], WatchProviderEntry.fromJson),
      ),
      ads: List.unmodifiable(
        parseJsonList(json['ads'], WatchProviderEntry.fromJson),
      ),
      rent: List.unmodifiable(
        parseJsonList(json['rent'], WatchProviderEntry.fromJson),
      ),
      buy: List.unmodifiable(
        parseJsonList(json['buy'], WatchProviderEntry.fromJson),
      ),
    );
  }

  @override
  List<Object?> get props => [
    tmdbId,
    region,
    availableRegions,
    link,
    attribution,
    stream,
    free,
    ads,
    rent,
    buy,
  ];
}
