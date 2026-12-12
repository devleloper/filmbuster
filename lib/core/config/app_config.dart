import 'package:flutter/foundation.dart';

import 'data_source_mode.dart';

/// How Cinema mode behaves on web builds (`--dart-define=CINEMA_WEB=...`).
enum CinemaWebMode { off, sameOrigin }

/// Build-time configuration from `--dart-define` or `--dart-define-from-file`.
abstract final class AppConfig {
  static const String _compileTimeBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );

  static const String _compileTimeCinemaWeb = String.fromEnvironment(
    'CINEMA_WEB',
  );

  /// Lays the app out for a remote control on any device, for trying the
  /// TV layout on a phone or desktop.
  static const bool forceLeanback = bool.fromEnvironment('FORCE_LEANBACK');

  /// The pre-configured backend URL, or `null` when none is configured.
  static String? get baseUrl => normalizeBaseUrl(_compileTimeBaseUrl);

  static DataSourceMode get dataSource =>
      baseUrl == null ? DataSourceMode.demo : DataSourceMode.live;

  /// Web Cinema mode policy (`off` by default unless `same-origin` is set).
  static CinemaWebMode get cinemaWebMode =>
      parseCinemaWebMode(_compileTimeCinemaWeb);

  /// Whether Cinema mode is unavailable on this build (public web with
  /// `CINEMA_WEB=off`).
  static bool get isCinemaBlockedOnWeb =>
      resolveCinemaBlockedOnWeb(isWeb: kIsWeb, cinemaWebMode: cinemaWebMode);

  /// Whether this web build connects automatically to its own origin.
  static bool get isSameOriginWeb =>
      resolveSameOriginWeb(isWeb: kIsWeb, cinemaWebMode: cinemaWebMode);

  static bool resolveCinemaBlockedOnWeb({
    required bool isWeb,
    required CinemaWebMode cinemaWebMode,
  }) => isWeb && cinemaWebMode == CinemaWebMode.off;

  static bool resolveSameOriginWeb({
    required bool isWeb,
    required CinemaWebMode cinemaWebMode,
  }) => isWeb && cinemaWebMode == CinemaWebMode.sameOrigin;

  @visibleForTesting
  static CinemaWebMode parseCinemaWebMode(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized == 'same-origin'
        ? CinemaWebMode.sameOrigin
        : CinemaWebMode.off;
  }

  @visibleForTesting
  static String? normalizeBaseUrl(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
