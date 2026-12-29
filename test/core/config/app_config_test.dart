import 'dart:convert';

import 'package:filmbuster/core/config/app_config.dart';
import 'package:filmbuster/core/config/data_source_mode.dart';
import 'package:filmbuster/core/config/endpoint_config_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig.normalizeBaseUrl', () {
    test('keeps a non-blank value', () {
      expect(
        AppConfig.normalizeBaseUrl('https://cinema.home.arpa'),
        'https://cinema.home.arpa',
      );
    });

    test('is null for empty or blank values', () {
      expect(AppConfig.normalizeBaseUrl(''), isNull);
      expect(AppConfig.normalizeBaseUrl('   '), isNull);
    });

    test('rejects staging placeholder domains', () {
      expect(AppConfig.normalizeBaseUrl('https://app.staging.example'), isNull);
      expect(AppConfig.isPlaceholderUrl('https://app.staging.example'), isTrue);
      expect(AppConfig.isPlaceholderUrl('https://cinema.home.arpa'), isFalse);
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
        AppConfig.normalizeBaseUrl('http://cinema.home.arpa', production: true),
        isNull,
      );
      expect(
        AppConfig.normalizeBaseUrl(
          'https://cinema.home.arpa',
          production: true,
        ),
        'https://cinema.home.arpa',
      );
    });
  });

  test('public build defaults to clean BYO-server configuration', () {
    expect(AppConfig.environment, AppEnvironment.production);
    expect(AppConfig.defaultToCinema, isFalse);
    expect(AppConfig.debugLoggingEnabled, isFalse);
    expect(AppConfig.cinemaWebMode, CinemaWebMode.sameOrigin);
    expect(AppConfig.baseUrl, isNull);
    expect(AppConfig.dataSource, DataSourceMode.demo);
    expect(AppConfig.forceLeanback, isFalse);
  });

  group('EndpointConfigResolver', () {
    final now = DateTime.utc(2026, 12, 29, 12);

    String makeManifest({
      int version = 2,
      String endpoint = 'https://cinema.home.arpa',
      String issuedAt = '2026-12-29T00:00:00Z',
      String expiresAt = '2027-01-29T00:00:00Z',
      String signature = 'valid-sig',
    }) => jsonEncode({
      'version': version,
      'endpoint': endpoint,
      'issuedAt': issuedAt,
      'expiresAt': expiresAt,
      'signature': signature,
    });

    test('accepts valid signed HTTPS endpoint update with higher version', () {
      final resolved = EndpointConfigResolver.verifyAndResolve(
        rawJson: makeManifest(),
        currentVersion: 1,
        verifySignature: (_, sig) => sig == 'valid-sig',
        now: now,
      );
      expect(resolved, Uri.parse('https://cinema.home.arpa'));
    });

    test(
      'rejects invalid signature, downgrade, expiry, HTTP, or localhost',
      () {
        expect(
          EndpointConfigResolver.verifyAndResolve(
            rawJson: makeManifest(signature: 'bad-sig'),
            currentVersion: 1,
            verifySignature: (_, sig) => sig == 'valid-sig',
            now: now,
          ),
          isNull,
        );
        expect(
          EndpointConfigResolver.verifyAndResolve(
            rawJson: makeManifest(version: 1),
            currentVersion: 1,
            verifySignature: (_, _) => true,
            now: now,
          ),
          isNull,
        );
        expect(
          EndpointConfigResolver.verifyAndResolve(
            rawJson: makeManifest(expiresAt: '2026-12-28T00:00:00Z'),
            currentVersion: 1,
            verifySignature: (_, _) => true,
            now: now,
          ),
          isNull,
        );
        expect(
          EndpointConfigResolver.verifyAndResolve(
            rawJson: makeManifest(endpoint: 'http://cinema.home.arpa'),
            currentVersion: 1,
            verifySignature: (_, _) => true,
            now: now,
          ),
          isNull,
        );
        expect(
          EndpointConfigResolver.verifyAndResolve(
            rawJson: makeManifest(endpoint: 'https://127.0.0.1:8443'),
            currentVersion: 1,
            verifySignature: (_, _) => true,
            now: now,
          ),
          isNull,
        );
      },
    );
  });
}
