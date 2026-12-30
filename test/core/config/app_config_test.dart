import 'package:filmbuster/core/config/app_config.dart';
import 'package:filmbuster/core/config/data_source_mode.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig.normalizeBaseUrl', () {
    test('keeps a non-blank value', () {
      expect(
        AppConfig.normalizeBaseUrl('https://api.example.com'),
        'https://api.example.com',
      );
    });

    test('is null for an empty value', () {
      expect(AppConfig.normalizeBaseUrl(''), isNull);
    });

    test('is null for a blank value', () {
      expect(AppConfig.normalizeBaseUrl('   '), isNull);
    });

    test('trims surrounding whitespace', () {
      expect(
        AppConfig.normalizeBaseUrl(' https://cinema.example.org:8443 '),
        'https://cinema.example.org:8443',
      );
    });

    test('rejects staging placeholder domains', () {
      expect(
        AppConfig.normalizeBaseUrl('https://filmbuster-new.staging.example'),
        isNull,
      );
      expect(AppConfig.isPlaceholderUrl('https://app.staging.example'), isTrue);
      expect(
        AppConfig.isPlaceholderUrl('https://cinema.example.org:8443'),
        isFalse,
      );
    });

    test('rejects localhost, loopback, and plain HTTP in production mode', () {
      expect(
        AppConfig.normalizeBaseUrl('http://localhost:8080', production: true),
        isNull,
      );
      expect(
        AppConfig.normalizeBaseUrl('https://127.0.0.1:8443', production: true),
        isNull,
      );
      expect(
        AppConfig.normalizeBaseUrl(
          'http://192.168.1.50:8080',
          production: true,
        ),
        isNull,
      );
      expect(
        AppConfig.normalizeBaseUrl(
          'https://192.168.1.50:8443',
          production: true,
        ),
        'https://192.168.1.50:8443',
      );
      expect(
        AppConfig.normalizeBaseUrl(
          'https://cinema.example.org',
          production: true,
        ),
        'https://cinema.example.org',
      );
    });
  });

  test('Offline Demo mode is the default without compile-time defines', () {
    expect(AppConfig.environment, AppEnvironment.production);
    expect(AppConfig.isProduction, isTrue);
    expect(AppConfig.defaultToCinema, isFalse);
    expect(AppConfig.debugLoggingEnabled, isFalse);
    expect(AppConfig.cinemaWebMode, CinemaWebMode.off);
    expect(AppConfig.baseUrl, isNull);
    expect(AppConfig.dataSource, DataSourceMode.demo);
  });

  test('without --dart-define the layout follows the device', () {
    expect(AppConfig.forceLeanback, isFalse);
  });

  group('AppConfig build flavors and legacy migration', () {
    test('defaults to public flavor unless official or dev is specified', () {
      expect(AppConfig.parseBuildFlavor(''), AppBuildFlavor.public);
      expect(AppConfig.parseBuildFlavor('public'), AppBuildFlavor.public);
      expect(AppConfig.parseBuildFlavor('community'), AppBuildFlavor.public);
      expect(AppConfig.parseBuildFlavor('official'), AppBuildFlavor.official);
      expect(AppConfig.parseBuildFlavor('prod'), AppBuildFlavor.official);
      expect(
        AppConfig.parseBuildFlavor('development'),
        AppBuildFlavor.development,
      );
      expect(
        AppConfig.parseBuildFlavor('', env: 'development'),
        AppBuildFlavor.development,
      );
      expect(AppConfig.isPublicBuild, isTrue);
      expect(AppConfig.isOfficialBuild, isFalse);
      expect(AppConfig.legacyMigrationHosts, isEmpty);
    });

    test('parses comma-separated legacy migration hosts safely', () {
      final hosts = AppConfig.parseLegacyMigrationHosts(
        ' old.example.test , 192.0.2.10, ',
      );
      expect(hosts, {'old.example.test', '192.0.2.10'});
      expect(
        AppConfig.isLegacyMigrationUrl(
          'https://OLD.example.test:8443',
          hosts: hosts,
        ),
        isTrue,
      );
      expect(
        AppConfig.isLegacyMigrationUrl('https://192.0.2.10:8443', hosts: hosts),
        isTrue,
      );
      expect(
        AppConfig.isLegacyMigrationUrl('https://new.example.org', hosts: hosts),
        isFalse,
      );
      expect(
        AppConfig.isLegacyMigrationUrl(
          'https://old.example.test',
          hosts: const <String>{},
        ),
        isFalse,
      );
    });
  });

  group('AppConfig.parseCinemaWebMode', () {
    test('defaults to off for empty or unknown values', () {
      expect(AppConfig.parseCinemaWebMode(''), CinemaWebMode.off);
      expect(AppConfig.parseCinemaWebMode('off'), CinemaWebMode.off);
      expect(AppConfig.parseCinemaWebMode('unknown'), CinemaWebMode.off);
    });

    test('parses same-origin case-insensitively with trimming', () {
      expect(
        AppConfig.parseCinemaWebMode('same-origin'),
        CinemaWebMode.sameOrigin,
      );
      expect(
        AppConfig.parseCinemaWebMode(' SAME-ORIGIN '),
        CinemaWebMode.sameOrigin,
      );
    });

    test('resolves web policies only on web builds', () {
      expect(
        AppConfig.resolveCinemaBlockedOnWeb(
          isWeb: true,
          cinemaWebMode: CinemaWebMode.off,
        ),
        isTrue,
      );
      expect(
        AppConfig.resolveCinemaBlockedOnWeb(
          isWeb: false,
          cinemaWebMode: CinemaWebMode.off,
        ),
        isFalse,
      );
      expect(
        AppConfig.resolveSameOriginWeb(
          isWeb: true,
          cinemaWebMode: CinemaWebMode.sameOrigin,
        ),
        isTrue,
      );
      expect(
        AppConfig.resolveSameOriginWeb(
          isWeb: false,
          cinemaWebMode: CinemaWebMode.sameOrigin,
        ),
        isFalse,
      );
    });
  });
}
