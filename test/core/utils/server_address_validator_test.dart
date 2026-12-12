import 'package:filmbuster/core/utils/server_address_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ServerAddressValidator.validate', () {
    test('rejects empty input', () {
      for (final input in ['', '   ']) {
        expect(
          ServerAddressValidator.validate(input),
          isA<ServerAddressInvalid>().having(
            (r) => r.message,
            'message',
            ServerAddressValidator.emptyMessage,
          ),
        );
      }
    });

    test('defaults missing scheme to https and preserves port and path', () {
      final result = ServerAddressValidator.validate(
        'media.home.arpa:8080/filmbuster/',
      );
      expect(
        result,
        isA<ServerAddressValid>().having(
          (r) => r.uri.toString(),
          'uri',
          'https://media.home.arpa:8080/filmbuster',
        ),
      );
    });

    test('rejects spaces, unsupported schemes, and userinfo', () {
      for (final input in [
        'not a url',
        'ftp://media.home.arpa',
        'https://user:pass@media.home.arpa',
        'justaword',
      ]) {
        expect(
          ServerAddressValidator.validate(input),
          isA<ServerAddressInvalid>().having(
            (r) => r.message,
            'message',
            ServerAddressValidator.malformedMessage,
          ),
          reason: input,
        );
      }
    });

    test('rejects query strings and fragments', () {
      for (final input in [
        'https://media.home.arpa?token=1',
        'https://media.home.arpa#section',
      ]) {
        expect(
          ServerAddressValidator.validate(input),
          isA<ServerAddressInvalid>().having(
            (r) => r.message,
            'message',
            ServerAddressValidator.queryOrFragmentMessage,
          ),
        );
      }
    });

    test('allows plain http only for private/local hosts', () {
      for (final allowed in [
        'http://localhost:8080',
        'http://127.0.0.1:8080',
        'http://10.0.0.5:8080',
        'http://172.16.0.10:8080',
        'http://172.31.255.1:8080',
        'http://192.168.1.42:8080',
        'http://100.64.0.2:8080',
        'http://169.254.1.1:8080',
        'http://[::1]:8080',
        'http://[fd00::1]:8080',
        'http://media.home.arpa:8080',
        'http://nas.local:8080',
      ]) {
        expect(
          ServerAddressValidator.validate(allowed),
          isA<ServerAddressValid>(),
          reason: '$allowed should be allowed',
        );
      }

      for (final blocked in [
        'http://example.com',
        'http://8.8.8.8:8080',
        'http://172.32.0.1:8080',
        'http://100.128.0.1:8080',
      ]) {
        expect(
          ServerAddressValidator.validate(blocked),
          isA<ServerAddressInvalid>().having(
            (r) => r.message,
            'message',
            ServerAddressValidator.publicHttpMessage,
          ),
          reason: '$blocked should require https',
        );
      }
    });
  });
}
