import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/data/local/bundled_catalog.dart';
import 'package:filmbuster/data/local/demo_movie_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/disk_assets.dart';

void main() {
  late BundledCatalog catalog;
  late DemoMovieRepository movies;

  setUp(() {
    catalog = bundledCatalogFromDisk();
    movies = DemoMovieRepository(catalog);
  });

  test('popular is the curated order', () async {
    final order = (await catalog.load()).order;
    expect((await movies.getPopular()).map((m) => m.id), order);
  });

  test('top rated is newest first', () async {
    final years = (await movies.getTopRated()).map((m) => m.releaseYear!);
    expect(years.toList(), [...years]..sort((a, b) => b.compareTo(a)));
  });

  test('trending is the showcase order', () async {
    final showcase = (await catalog.load()).showcase;
    expect((await movies.getTrending()).map((m) => m.id), showcase);
  });

  test('details suggest no similar titles and no trailers', () async {
    final detail = await movies.getDetails(45745);
    expect(detail.title, 'Sintel');
    expect(detail.crew.single.job, 'Director');
    expect(detail.similar, isEmpty);
    expect(detail.trailers, isEmpty);
  });

  test('overviews follow the language without a restart', () async {
    var language = 'en';
    final localized = DemoMovieRepository(
      catalog,
      languageCode: () => language,
    );
    final cyrillic = RegExp('[а-яё]', caseSensitive: false);
    expect(
      (await localized.getDetails(45745)).overview,
      isNot(contains(cyrillic)),
    );

    language = 'ru';

    expect((await localized.getDetails(45745)).overview, contains(cyrillic));
    for (final movie in await localized.getPopular()) {
      expect(movie.overview, contains(cyrillic), reason: movie.title);
    }
  });

  test('a language without a translation gets the English overview', () async {
    final german = DemoMovieRepository(catalog, languageCode: () => 'de');
    expect(
      (await german.getDetails(45745)).overview,
      (await movies.getDetails(45745)).overview,
    );
  });

  test('an unknown id is NotFoundFailure', () async {
    await expectLater(movies.getDetails(1), throwsA(isA<NotFoundFailure>()));
  });

  test('search matches substrings case-insensitively', () async {
    final results = await movies.search('STEEL');
    expect(results.map((m) => m.title), ['Tears of Steel']);
  });

  test('search tolerates typos and word order', () async {
    expect((await movies.search('sintle')).map((m) => m.id), [45745]);
    expect((await movies.search('bunny big buck')).map((m) => m.id), [10378]);
  });

  test('an empty query finds nothing', () async {
    expect(await movies.search('   '), isEmpty);
  });

  test('a query matching no title finds nothing', () async {
    expect(await movies.search('zzzz'), isEmpty);
  });
}
