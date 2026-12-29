import 'package:flutter/foundation.dart';

import 'data_source_mode.dart';

/// How Cinema mode behaves on web builds (`--dart-define=CINEMA_WEB=...`).
enum CinemaWebMode { off, sameOrigin }

/// Build environment (`production` unless `APP_ENV=development` is set).
enum AppEnvironment { production, development }

/// Build-time configuration from `--dart-define` or `--dart-define-from-file`.
abstract final class AppConfig {
  static const String _compileTimeEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'production',
  );

  static const String _compileTimeBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );

  static const String _compileTimeCinemaWeb = String.fromEnvironment(
    'CINEMA_WEB',
    defaultValue: 'same-origin',
  );

  static const bool _compileTimeAutoStartCinemaWeb = bool.fromEnvironment(
    'CINEMA_WEB_AUTO_START',
    defaultValue: true,
  );

  /// Opens clean installs in Cinema mode when a backend URL is compiled in or
  /// `CINEMA_DEFAULT=true` is passed, without overriding explicit user choices.
  static const bool _compileTimeDefaultToCinema = bool.fromEnvironment(
    'CINEMA_DEFAULT',
  );

  static bool get defaultToCinema =>
      _compileTimeDefaultToCinema || baseUrl != null;

  /// Verbose HTTP request logging in debug builds (`DEBUG_LOGGING=true`).
  static const bool _compileTimeDebugLogging = bool.fromEnvironment(
    'DEBUG_LOGGING',
    defaultValue: false,
  );

  /// Lays the app out for a remote control on any device, for trying the
  /// TV layout on a phone or desktop.
  static const bool forceLeanback = bool.fromEnvironment('FORCE_LEANBACK');

  static AppEnvironment get environment => parseEnvironment(_compileTimeEnv);

  static bool get isProduction => environment == AppEnvironment.production;

  static bool get debugLoggingEnabled => kDebugMode && _compileTimeDebugLogging;

  /// The pre-configured backend URL, or `null` when none is configured.
  static String? get baseUrl =>
      normalizeBaseUrl(_compileTimeBaseUrl, production: isProduction);

  static DataSourceMode get dataSource =>
      baseUrl == null ? DataSourceMode.demo : DataSourceMode.live;

  /// Web Cinema mode policy (`same-origin` by default).
  static CinemaWebMode get cinemaWebMode =>
      parseCinemaWebMode(_compileTimeCinemaWeb);

  static bool get isCinemaBlockedOnWeb =>
      resolveCinemaBlockedOnWeb(isWeb: kIsWeb, cinemaWebMode: cinemaWebMode);

  static bool get isSameOriginWeb =>
      resolveSameOriginWeb(isWeb: kIsWeb, cinemaWebMode: cinemaWebMode);

  static bool get autoStartSameOriginCinema =>
      isSameOriginWeb && _compileTimeAutoStartCinemaWeb;

  static bool resolveCinemaBlockedOnWeb({
    required bool isWeb,
    required CinemaWebMode cinemaWebMode,
  }) => isWeb && cinemaWebMode == CinemaWebMode.off;

  static bool resolveSameOriginWeb({
    required bool isWeb,
    required CinemaWebMode cinemaWebMode,
  }) => isWeb && cinemaWebMode == CinemaWebMode.sameOrigin;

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

  static String? normalizeBaseUrl(String value, {bool production = false}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    if (isPlaceholderUrl(trimmed)) return null;
    if (production && isDisallowedProductionUrl(trimmed)) return null;
    return trimmed;
  }

  /// Rejects `.example` placeholder hosts.
  @visibleForTesting
  static bool isPlaceholderUrl(String value) {
    final parsed = Uri.tryParse(value.trim());
    final host = parsed?.host.toLowerCase() ?? '';
    if (host.isEmpty) return false;
    return host.endsWith('.staging.example') || host.endsWith('.example');
  }

  /// Rejects plain HTTP, loopback, and placeholder hosts in production builds.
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
