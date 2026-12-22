import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/data/local/bundled_catalog.dart';
import 'package:filmbuster/data/local/demo_person_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/disk_assets.dart';

void main() {
  late BundledCatalog catalog;
  late DemoPersonRepository people;

  setUp(() {
    catalog = bundledCatalogFromDisk();
    people = DemoPersonRepository(catalog);
  });

  test('a director has their catalogue titles', () async {
    final sintel = (await catalog.load()).movies[45745]!;
    final director = sintel.crew.single;

    final person = await people.getDetails(director.id);

    expect(person.name, director.name);
    expect((await people.getMovies(director.id)).map((m) => m.id), [45745]);
  });

  test('a filmography follows the language without a restart', () async {
    var language = 'en';
    final localized = DemoPersonRepository(
      catalog,
      languageCode: () => language,
    );
    final cyrillic = RegExp('[а-яё]', caseSensitive: false);
    final director = (await catalog.load()).movies[45745]!.crew.single;

    final inEnglish = (await localized.getMovies(director.id)).single;
    expect(inEnglish.overview, isNot(contains(cyrillic)));
    expect(inEnglish.tagline, isNot(contains(cyrillic)));

    language = 'ru';

    final inRussian = (await localized.getMovies(director.id)).single;
    expect(inRussian.overview, contains(cyrillic));
    expect(inRussian.tagline, contains(cyrillic));
  });

  test('a language without a translation gets the English texts', () async {
    final german = DemoPersonRepository(catalog, languageCode: () => 'de');
    final director = (await catalog.load()).movies[45745]!.crew.single;

    expect(
      await german.getMovies(director.id),
      await people.getMovies(director.id),
    );
  });

  test('an unknown person is NotFoundFailure', () async {
    await expectLater(people.getDetails(999), throwsA(isA<NotFoundFailure>()));
    await expectLater(people.getMovies(999), throwsA(isA<NotFoundFailure>()));
  });
}
