// GENERATED FILE — DO NOT EDIT DIRECTLY.
// Source: docs/api/openapi.yaml (Contract v1.3.0, sha256:511b9d136c04)
// Run `make generate-api` to regenerate.

abstract final class GeneratedApiContract {
  static const String version = '1.3.0';
  static const String specSha256 =
      '511b9d136c0411dda3bdb18ec37fdc6e213d21b8fddbc01855fddd4905b63f3e';

  static const String healthPath = '/api/v1/healthz';
  static const String readinessPath = '/api/v1/readyz';
  static const String capabilitiesPath = '/api/v1/capabilities';
  static const String searchPath = '/api/v1/tmdb/search';
  static const String popularPath = '/api/v1/tmdb/discover/popular';
  static const String topRatedPath = '/api/v1/tmdb/discover/top-rated';
  static const String trendingPath = '/api/v1/tmdb/trending';
  static const String moviePath = '/api/v1/tmdb/movie';
  static const String movieFactsPath = '/api/v1/movies/{tmdbId}/facts';
  static const String personPath = '/api/v1/tmdb/person';
  static const String playbackPath = '/api/v1/playback';
  static const String playbackPreparePath = '/api/v1/playback/prepare';
  static const String playbackTokenHeader = 'X-Playback-Token';
}
