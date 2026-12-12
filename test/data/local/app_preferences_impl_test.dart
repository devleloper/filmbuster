import 'package:filmbuster/data/local/app_preferences_impl.dart';
import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/shared_preferences.dart';

void main() {
  AppPreferencesImpl preferencesWith([Map<String, Object> stored = const {}]) =>
      AppPreferencesImpl(InMemorySharedPreferences(stored));

  group('mode', () {
    test('is demo when nothing is stored', () async {
      final preferences = preferencesWith();

      expect(await preferences.mode(), AppMode.demo);
    });

    test('reads back the mode that was set', () async {
      final preferences = preferencesWith();

      await preferences.setMode(AppMode.cinema);

      expect(await preferences.mode(), AppMode.cinema);
    });

    test('a later choice replaces the earlier one', () async {
      final preferences = preferencesWith();
      await preferences.setMode(AppMode.cinema);

      await preferences.setMode(AppMode.demo);

      expect(await preferences.mode(), AppMode.demo);
    });

    test('an unknown or mistyped stored value reads as demo', () async {
      for (final stored in <Object>['theatre', 1, true]) {
        final preferences = preferencesWith({'app.mode': stored});

        expect(await preferences.mode(), AppMode.demo, reason: '$stored');
      }
    });
  });

  group('accepted consent version', () {
    test('is null when consent was never given', () async {
      final preferences = preferencesWith();

      expect(await preferences.acceptedConsentVersion(), isNull);
    });

    test('reads back the version that was accepted', () async {
      final preferences = preferencesWith();

      await preferences.setAcceptedConsentVersion('cinema-consent-1');

      expect(await preferences.acceptedConsentVersion(), 'cinema-consent-1');
    });

    test('a newer acceptance replaces the older one', () async {
      final preferences = preferencesWith();
      await preferences.setAcceptedConsentVersion('cinema-consent-1');

      await preferences.setAcceptedConsentVersion('cinema-consent-2');

      expect(await preferences.acceptedConsentVersion(), 'cinema-consent-2');
    });

    test('a mistyped stored value reads as never accepted', () async {
      final preferences = preferencesWith({'cinema.consent_version': 1});

      expect(await preferences.acceptedConsentVersion(), isNull);
    });
  });

  group('server address', () {
    test('is null until one is set', () async {
      final preferences = preferencesWith();

      expect(await preferences.serverAddress(), isNull);
    });

    test('reads back the address that was set', () async {
      final preferences = preferencesWith();
      final address = Uri.parse('https://films.example.com:8443/api');

      await preferences.setServerAddress(address);

      expect(await preferences.serverAddress(), address);
    });

    test('a new address replaces the old one', () async {
      final preferences = preferencesWith();
      await preferences.setServerAddress(Uri.parse('https://old.example.com'));

      await preferences.setServerAddress(Uri.parse('http://192.168.1.20:8080'));

      expect(
        await preferences.serverAddress(),
        Uri.parse('http://192.168.1.20:8080'),
      );
    });

    test('an address that is not an http(s) URL with a host is rejected '
        'and the stored one is kept', () async {
      final preferences = preferencesWith();
      final kept = Uri.parse('https://films.example.com');
      await preferences.setServerAddress(kept);

      for (final address in [
        'ftp://films.example.com',
        'file:///etc/hosts',
        'javascript:alert(1)',
        'films.example.com',
        'https:films',
      ]) {
        await expectLater(
          preferences.setServerAddress(Uri.parse(address)),
          throwsArgumentError,
          reason: address,
        );
      }
      expect(await preferences.serverAddress(), kept);
    });

    test('an address with credentials, a query or a fragment is rejected '
        'and the stored one is kept', () async {
      final preferences = preferencesWith();
      final kept = Uri.parse('https://films.example.com');
      await preferences.setServerAddress(kept);

      for (final address in [
        'https://viewer:secret@films.example.com',
        'https://viewer@films.example.com',
        'https://films.example.com/?token=secret',
        'https://films.example.com/#token=secret',
      ]) {
        await expectLater(
          preferences.setServerAddress(Uri.parse(address)),
          throwsArgumentError,
          reason: address,
        );
      }
      expect(await preferences.serverAddress(), kept);
    });

    test(
      'a stored value that is not a plain http(s) URL reads as unset',
      () async {
        for (final stored in <Object>[
          'ftp://films.example.com',
          'http://[',
          7,
          'https://viewer:secret@films.example.com',
          'https://films.example.com/?token=secret',
          'https://films.example.com/#token=secret',
        ]) {
          final preferences = preferencesWith({
            'cinema.server_address': stored,
          });

          expect(await preferences.serverAddress(), isNull, reason: '$stored');
        }
      },
    );
  });

  group('playback position', () {
    test('is null when nothing is saved for the movie', () async {
      final preferences = preferencesWith();

      expect(await preferences.playbackPosition(AppMode.demo, 1), isNull);
    });

    test('reads back the position saved for the movie', () async {
      final preferences = preferencesWith();
      const position = Duration(minutes: 12, seconds: 5, milliseconds: 250);

      await preferences.setPlaybackPosition(AppMode.demo, 1, position);

      expect(await preferences.playbackPosition(AppMode.demo, 1), position);
      expect(await preferences.playbackPosition(AppMode.demo, 2), isNull);
    });

    test('a later position replaces the earlier one', () async {
      final preferences = preferencesWith();
      await preferences.setPlaybackPosition(
        AppMode.demo,
        1,
        const Duration(minutes: 1),
      );

      await preferences.setPlaybackPosition(
        AppMode.demo,
        1,
        const Duration(minutes: 9),
      );

      expect(
        await preferences.playbackPosition(AppMode.demo, 1),
        const Duration(minutes: 9),
      );
    });

    test(
      'demo and cinema keep separate positions for the same movie',
      () async {
        final preferences = preferencesWith();

        await preferences.setPlaybackPosition(
          AppMode.demo,
          1,
          const Duration(minutes: 3),
        );
        await preferences.setPlaybackPosition(
          AppMode.cinema,
          1,
          const Duration(minutes: 40),
        );

        expect(
          await preferences.playbackPosition(AppMode.demo, 1),
          const Duration(minutes: 3),
        );
        expect(
          await preferences.playbackPosition(AppMode.cinema, 1),
          const Duration(minutes: 40),
        );
      },
    );

    test('clearing a position in one mode keeps the other mode', () async {
      final preferences = preferencesWith();
      await preferences.setPlaybackPosition(
        AppMode.demo,
        1,
        const Duration(minutes: 3),
      );
      await preferences.setPlaybackPosition(
        AppMode.cinema,
        1,
        const Duration(minutes: 40),
      );

      await preferences.clearPlaybackPosition(AppMode.demo, 1);

      expect(await preferences.playbackPosition(AppMode.demo, 1), isNull);
      expect(
        await preferences.playbackPosition(AppMode.cinema, 1),
        const Duration(minutes: 40),
      );
    });

    test(
      'a mistyped or negative stored value reads as nothing saved',
      () async {
        for (final stored in <Object>['90s', 1.5, -1000]) {
          final preferences = preferencesWith({
            'playback_position.demo.1': stored,
          });

          expect(
            await preferences.playbackPosition(AppMode.demo, 1),
            isNull,
            reason: '$stored',
          );
        }
      },
    );
  });
}
