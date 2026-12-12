import 'package:filmbuster/core/logging/app_logger.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/debug_print.dart';

void main() {
  test('redactUrl drops the query, which may carry search terms', () {
    expect(
      AppLogger.redactUrl('https://api.example.com/api/v1/tmdb/search?q=dune'),
      'https://api.example.com/api/v1/tmdb/search?<redacted>',
    );
    expect(
      AppLogger.redactUrl('https://api.example.com/a'),
      'https://api.example.com/a',
    );
  });

  test('writes tagged lines through debugPrint', () {
    final lines = recordDebugPrint();

    const AppLogger('Http').warn('slow');

    expect(lines, ['[Http] WARN slow']);
  });

  test('keeps errors with their stack in the recent log', () {
    recordDebugPrint();

    const AppLogger('Api').error(
      'contract-mismatch',
      const FormatException('bad shape'),
      StackTrace.fromString('#0 parseMovie (movie.dart:1)'),
    );

    final log = AppLogger.recent.export();
    expect(log, contains('[Api] ERROR contract-mismatch'));
    expect(log, contains('bad shape'));
    expect(log, contains('parseMovie'));
  });

  test('strips URL queries from the recent log', () {
    recordDebugPrint();

    const AppLogger(
      'Image',
    ).warn('failed https://images.example.com/p.jpg?token=secret-42 twice');

    final log = AppLogger.recent.export();
    expect(log, contains('https://images.example.com/p.jpg?<redacted> twice'));
    expect(log, isNot(contains('secret-42')));
  });

  test('records an error in the recent log without printing it', () {
    final lines = recordDebugPrint();

    const AppLogger('Uncaught').record(
      'already-reported',
      StateError('quiet'),
      StackTrace.fromString('#0 quietFrame (quiet.dart:1)'),
    );

    expect(lines, isEmpty);
    final log = AppLogger.recent.export();
    expect(
      log,
      contains('[Uncaught] ERROR already-reported — Bad state: quiet'),
    );
    expect(log, contains('quietFrame'));
  });
}
