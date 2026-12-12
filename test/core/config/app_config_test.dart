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
        AppConfig.normalizeBaseUrl(' http://192.0.2.10:3000 '),
        'http://192.0.2.10:3000',
      );
    });
  });

  test('without --dart-define the app runs in demo mode', () {
    expect(AppConfig.baseUrl, isNull);
    expect(AppConfig.dataSource, DataSourceMode.demo);
  });

  test('without --dart-define the layout follows the device', () {
    expect(AppConfig.forceLeanback, isFalse);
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
