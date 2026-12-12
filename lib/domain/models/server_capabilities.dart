import 'package:equatable/equatable.dart';

import 'json_parsing.dart';

/// Feature flags advertised by `/api/v1/capabilities`.
class ServerFeatures extends Equatable {
  const ServerFeatures({
    this.library = false,
    this.transcode = false,
    this.watchProviders = false,
  });

  final bool library;
  final bool transcode;
  final bool watchProviders;

  factory ServerFeatures.fromJson(Map<String, dynamic> json) => ServerFeatures(
    library: json['library'] as bool? ?? false,
    transcode: json['transcode'] as bool? ?? false,
    watchProviders: json['watchProviders'] as bool? ?? false,
  );

  @override
  List<Object?> get props => [library, transcode, watchProviders];
}

/// Server features and enabled providers returned by
/// `GET /api/v1/capabilities`.
class ServerCapabilities extends Equatable {
  const ServerCapabilities({
    required this.version,
    required this.providers,
    required this.features,
  });

  final String version;
  final List<String> providers;
  final ServerFeatures features;

  factory ServerCapabilities.fromJson(Map<String, dynamic> json) {
    final rawProviders = json['providers'];
    if (rawProviders is! List) {
      throw FormatException(
        'Expected providers array but got ${rawProviders.runtimeType}',
      );
    }
    return ServerCapabilities(
      version: json['version'] as String,
      providers: List<String>.unmodifiable(rawProviders.cast<String>()),
      features: ServerFeatures.fromJson(parseJsonObject(json['features'])),
    );
  }

  /// Human-readable summary of capabilities enabled on the server.
  String describeFeatures() {
    final labels = <String>[
      if (providers.contains('openmovies')) 'Open movies',
      if (providers.contains('publicdomain')) 'Public domain',
      if (features.library) 'Library',
    ];
    return labels.isEmpty ? 'TMDB catalogue' : labels.join(' · ');
  }

  @override
  List<Object?> get props => [version, providers, features];
}
