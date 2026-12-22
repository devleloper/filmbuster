import 'package:filmbuster/l10n/app_localizations_en.dart';
import 'package:filmbuster/l10n/app_localizations_ru.dart';
import 'package:filmbuster/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final english = AppLocalizationsEn();
  final russian = AppLocalizationsRu();

  for (final (bytes, inEnglish, inRussian) in [
    (239096915, '239 MB', '239 МБ'),
    (119976502, '120 MB', '120 МБ'),
    (999000000, '999 MB', '999 МБ'),
    (1000000000, '1.0 GB', '1,0 ГБ'),
    (1536000000, '1.5 GB', '1,5 ГБ'),
    (12340000000, '12.3 GB', '12,3 ГБ'),
  ]) {
    test('$bytes bytes are $inEnglish', () {
      expect(english.fileSize(bytes), inEnglish);
      expect(russian.fileSize(bytes), inRussian);
    });
  }

  test('a size that rounds up to a thousand megabytes is a gigabyte', () {
    expect(english.fileSize(999600000), '1.0 GB');
  });
}
