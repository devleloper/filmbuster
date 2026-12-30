import 'package:flutter/foundation.dart';

import 'data_source_mode.dart';

/// How Cinema mode behaves on web builds (`--dart-define=CINEMA_WEB=...`).
enum CinemaWebMode { off, sameOrigin }

/// Build environment (`production` by default across all platforms).
enum AppEnvironment { production, development }

/// Distribution build flavor (`--dart-define=BUILD_FLAVOR=public|official|development`).
///
/// - [public]: Community/open-source build. Boots in offline Demo mode with zero
///   built-in server URL; users may opt into Cinema and enter their own backend.
/// - [official]: Official production build configured exclusively via private
///   CI/CD `--dart-define` values (`API_BASE_URL`, `CINEMA_WEB=same-origin`,
///   optional `MIGRATE_LEGACY_HOSTS`). Preserves explicit user consent while
///   auto-connecting without manual server URL entry.
/// - [development]: Local development build permitting localhost/LAN HTTP endpoints.
enum AppBuildFlavor { public, official, development }

/// Single Source of Truth for Filmbuster client runtime configuration.
///
/// Public builds contain zero private endpoints, IP addresses, or custom CA
/// certificates. Official builds receive their production endpoint solely at
/// build time from private CI/CD configuration.
abstract final class AppConfig {
  static const String _compileTimeFlavor = String.fromEnvironment(
    'BUILD_FLAVOR',
  );

  static const String _compileTimeEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'production',
  );

  static const String _compileTimeBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );

  static const bool _hasCompileTimeCinemaWeb = bool.hasEnvironment(
    'CINEMA_WEB',
  );

  static const String _compileTimeCinemaWeb = String.fromEnvironment(
    'CINEMA_WEB',
    defaultValue: 'off',
  );

  static const bool _hasCompileTimeAutoStartCinemaWeb = bool.hasEnvironment(
    'CINEMA_WEB_AUTO_START',
  );

  static const bool _compileTimeAutoStartCinemaWeb = bool.fromEnvironment(
    'CINEMA_WEB_AUTO_START',
  );

  static const bool _hasCompileTimeDefaultToCinema = bool.hasEnvironment(
    'CINEMA_DEFAULT',
  );

  static const bool _compileTimeDefaultToCinema = bool.fromEnvironment(
    'CINEMA_DEFAULT',
  );

  /// Optional comma-separated list of superseded hostnames supplied ONLY by
  /// private CI/CD (`--dart-define=MIGRATE_LEGACY_HOSTS=...`) so existing
  /// users transparently migrate to the current HTTPS endpoint on upgrade.
  static const String _compileTimeLegacyMigrationHosts = String.fromEnvironment(
    'MIGRATE_LEGACY_HOSTS',
  );

  /// Production default: verbose debug HTTP logging is disabled.
  static const bool _compileTimeDebugLogging = bool.fromEnvironment(
    'DEBUG_LOGGING',
  );

  /// Lays the app out for a remote control on any device, for trying the
  /// TV layout on a phone or desktop.
  static const bool forceLeanback = bool.fromEnvironment('FORCE_LEANBACK');

  static AppBuildFlavor get buildFlavor =>
      parseBuildFlavor(_compileTimeFlavor, env: _compileTimeEnv);

  static bool get isOfficialBuild => buildFlavor == AppBuildFlavor.official;

  static bool get isPublicBuild => buildFlavor == AppBuildFlavor.public;

  static bool get isDevelopmentBuild =>
      buildFlavor == AppBuildFlavor.development;

  static AppEnvironment get environment => isDevelopmentBuild
      ? AppEnvironment.development
      : parseEnvironment(_compileTimeEnv);

  static bool get isProduction => environment == AppEnvironment.production;

  static bool get debugLoggingEnabled => kDebugMode && _compileTimeDebugLogging;

  /// Whether Cinema Mode is the preferred default once consent is accepted.
  /// Defaults to `false` for public builds and `true` for official builds.
  static bool get defaultToCinema => _hasCompileTimeDefaultToCinema
      ? _compileTimeDefaultToCinema
      : isOfficialBuild;

  /// Optional compile-time backend URL (null by default; rejects localhost,
  /// loopback, cleartext HTTP, and placeholder hosts in production).
  static String? get baseUrl =>
      normalizeBaseUrl(_compileTimeBaseUrl, production: isProduction);

  static DataSourceMode get dataSource =>
      baseUrl == null ? DataSourceMode.demo : DataSourceMode.live;

  /// Web Cinema mode policy (`off` by default in public builds; `same-origin`
  /// by default in official builds unless overridden via `CINEMA_WEB`).
  static CinemaWebMode get cinemaWebMode => _hasCompileTimeCinemaWeb
      ? parseCinemaWebMode(_compileTimeCinemaWeb)
      : (isOfficialBuild ? CinemaWebMode.sameOrigin : CinemaWebMode.off);

  static bool get isCinemaBlockedOnWeb =>
      resolveCinemaBlockedOnWeb(isWeb: kIsWeb, cinemaWebMode: cinemaWebMode);

  static bool get isSameOriginWeb =>
      resolveSameOriginWeb(isWeb: kIsWeb, cinemaWebMode: cinemaWebMode);

  static bool get autoStartSameOriginCinema =>
      isSameOriginWeb &&
      (_hasCompileTimeAutoStartCinemaWeb
          ? _compileTimeAutoStartCinemaWeb
          : isOfficialBuild);

  /// Parsed set of legacy hostnames to migrate automatically on upgrade.
  /// Empty in public builds.
  static Set<String> get legacyMigrationHosts =>
      parseLegacyMigrationHosts(_compileTimeLegacyMigrationHosts);

  static bool resolveCinemaBlockedOnWeb({
    required bool isWeb,
    required CinemaWebMode cinemaWebMode,
  }) => isWeb && cinemaWebMode == CinemaWebMode.off;

  static bool resolveSameOriginWeb({
    required bool isWeb,
    required CinemaWebMode cinemaWebMode,
  }) => isWeb && cinemaWebMode == CinemaWebMode.sameOrigin;

  @visibleForTesting
  static AppBuildFlavor parseBuildFlavor(
    String value, {
    String env = 'production',
  }) {
    final normalized = value.trim().toLowerCase();
    return switch (normalized) {
      'official' || 'prod' || 'production' => AppBuildFlavor.official,
      'development' || 'dev' => AppBuildFlavor.development,
      'public' || 'community' => AppBuildFlavor.public,
      '' =>
        parseEnvironment(env) == AppEnvironment.development
            ? AppBuildFlavor.development
            : AppBuildFlavor.public,
      _ => AppBuildFlavor.public,
    };
  }

  @visibleForTesting
  static AppEnvironment parseEnvironment(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized == 'development' || normalized == 'dev'
        ? AppEnvironment.development
        : AppEnvironment.production;
  }

  @visibleForTesting
  static CinemaWebMode parseCinemaWebMode(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized == 'same-origin'
        ? CinemaWebMode.sameOrigin
        : CinemaWebMode.off;
  }

  @visibleForTesting
  static Set<String> parseLegacyMigrationHosts(String raw) {
    if (raw.trim().isEmpty) return const <String>{};
    final out = <String>{};
    for (final part in raw.split(',')) {
      final cleaned = part.trim().toLowerCase();
      if (cleaned.isNotEmpty) {
        out.add(cleaned);
      }
    }
    return Set<String>.unmodifiable(out);
  }

  /// Whether [value] targets one of the build-time [legacyMigrationHosts]
  /// that should transparently cut over to the current verified HTTPS endpoint.
  static bool isLegacyMigrationUrl(String value, {Set<String>? hosts}) {
    final targets = hosts ?? legacyMigrationHosts;
    if (targets.isEmpty) return false;
    final host = Uri.tryParse(value.trim())?.host.toLowerCase() ?? '';
    return host.isNotEmpty && targets.contains(host);
  }

  static String? normalizeBaseUrl(String value, {bool production = false}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    if (isPlaceholderUrl(trimmed)) return null;
    if (production && isDisallowedProductionUrl(trimmed)) return null;
    return trimmed;
  }

  /// Rejects well-known staging/example placeholder hosts from active release
  /// configuration so clients never ship pointing at stub endpoints.
  @visibleForTesting
  static bool isPlaceholderUrl(String value) {
    final parsed = Uri.tryParse(value.trim());
    final host = parsed?.host.toLowerCase() ?? '';
    if (host.isEmpty) return false;
    return host == 'filmbuster-new.staging.example' ||
        host.endsWith('.staging.example') ||
        host.endsWith('.example');
  }

  /// Rejects local development hosts (`localhost`, `127.0.0.1`, `::1`,
  /// `0.0.0.0`, `10.0.2.2`) and insecure cleartext HTTP URLs in production.
  static bool isDisallowedProductionUrl(String value) {
    final parsed = Uri.tryParse(value.trim());
    if (parsed == null || !parsed.isScheme('https')) return true;
    final host = parsed.host.toLowerCase();
    if (host.isEmpty) return true;
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '::1' ||
        host == '0.0.0.0' ||
        host == '10.0.2.2' ||
        host.endsWith('.localhost') ||
        isPlaceholderUrl(value);
  }
}
