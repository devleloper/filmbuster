import 'package:filmbuster/domain/services/query_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QueryNormalizer', () {
    test('normalizes whitespace cleanly', () {
      expect(QueryNormalizer.normalize('  Spider   Man  '), 'Spider Man');
    });

    test('swaps mistaken English QWERTY layout to Russian Cyrillic', () {
      expect(QueryNormalizer.swapKeyboardLayout('cgfqlth vty'), 'спайдер мен');
      expect(
        QueryNormalizer.swapKeyboardLayout('bynthcntkkfh'),
        'интерстеллар',
      );
    });

    test('swaps mistaken Russian layout to English QWERTY', () {
      expect(QueryNormalizer.swapKeyboardLayout('ашпре сдги'), 'fight club');
    });

    test('does not swap already mixed-script queries', () {
      expect(QueryNormalizer.swapKeyboardLayout('Дюна Dune'), isNull);
    });

    test('transliterates Cyrillic to Latin and Latin to Cyrillic', () {
      expect(
        QueryNormalizer.transliterateRuToEn('интерстеллар'),
        'interstellar',
      );
      expect(QueryNormalizer.transliterateEnToRu('dyuna'), 'дюна');
    });

    test(
      'fallbackQueries deduplicates and orders layout swap before translit',
      () {
        final candidates = QueryNormalizer.fallbackQueries('cgfqlth vty');
        expect(candidates, isNotEmpty);
        expect(candidates.first, 'спайдер мен');
        expect(candidates.toSet().length, candidates.length);
      },
    );
  });
}
