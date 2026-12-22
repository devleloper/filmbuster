import 'dart:convert';

import '../../domain/models/content_license.dart';
import '../../domain/models/json_parsing.dart';
import '../../domain/models/movie_source.dart';
import '../../domain/models/open_movie.dart';
import '../../domain/models/tmdb_movie_details.dart';
import '../../domain/models/tmdb_person_details.dart';

/// Texts of a movie by language code.
typedef _Translations = Map<String, ({String? tagline, String? overview})>;

/// The parsed `catalog.json`. Every reference is checked while parsing, so
/// a [CatalogContents] is always internally consistent.
class CatalogContents {
  const CatalogContents._({
    required this.order,
    required this.showcase,
    required this.movies,
    required Map<int, _Translations> translations,
    required this.people,
    required this.openMovies,
    required this.sources,
  }) : _translations = translations;

  static const int _schemaVersion = 1;
  static const String _providerId = 'bundled';
  static const String providerName = 'Open movies';

  /// Curated order of all movie ids.
  final List<int> order;

  /// The order in which the Home showcase presents the movies.
  final List<int> showcase;
  final Map<int, TmdbMovieDetails> movies;

  final Map<int, _Translations> _translations;
  final Map<int, TmdbPersonDetails> people;
  final Map<int, OpenMovie> openMovies;
  final Map<int, List<MovieSource>> sources;

  /// The movie with its texts in [languageCode] when they are translated.
  TmdbMovieDetails? movie(int id, {required String languageCode}) {
    final texts = _translations[id]?[languageCode];
    return movies[id]?.copyWith(
      tagline: texts?.tagline,
      overview: texts?.overview,
    );
  }

  /// Throws [FormatException] or [TypeError] for any schema violation.
  factory CatalogContents.parse(String raw) {
    final json = parseJsonObject(jsonDecode(raw));
    final version = json['schemaVersion'] as int;
    if (version != _schemaVersion) {
      throw FormatException('Unsupported schemaVersion $version');
    }

    final people = _people(json['people']);
    final movies = <int, TmdbMovieDetails>{};
    final translations = <int, _Translations>{};
    final openMovies = <int, OpenMovie>{};
    final sources = <int, List<MovieSource>>{};
    for (final item in json['movies'] as List<dynamic>) {
      final entry = parseJsonObject(item);
      final details = TmdbMovieDetails.fromJson(entry);
      if (movies.containsKey(details.id)) {
        throw FormatException('Duplicate movie id ${details.id}');
      }
      for (final credit in details.credits) {
        if (!people.containsKey(credit.id)) {
          throw FormatException('Unknown person id ${credit.id}');
        }
      }
      final open = parseJsonObject(entry['openMovie']);
      movies[details.id] = details;
      translations[details.id] = _translationsOf(entry['translations']);
      openMovies[details.id] = _openMovie(details, open);
      sources[details.id] = _sources(open);
    }

    return CatalogContents._(
      order: _order(json, 'order', movies.keys),
      showcase: _order(json, 'showcase', movies.keys),
      movies: Map.unmodifiable(movies),
      translations: Map.unmodifiable(translations),
      people: Map.unmodifiable(people),
      openMovies: Map.unmodifiable(openMovies),
      sources: Map.unmodifiable(sources),
    );
  }

  static _Translations _translationsOf(Object? raw) {
    final languages = parseJsonObject(raw ?? const <String, dynamic>{});
    return languages.map((languageCode, texts) {
      final entry = parseJsonObject(texts);
      return MapEntry(languageCode, (
        tagline: entry['tagline'] as String?,
        overview: entry['overview'] as String?,
      ));
    });
  }

  static Map<int, TmdbPersonDetails> _people(Object? raw) {
    final people = <int, TmdbPersonDetails>{};
    for (final person in parseJsonList(raw, TmdbPersonDetails.fromJson)) {
      if (people.containsKey(person.id)) {
        throw FormatException('Duplicate person id ${person.id}');
      }
      people[person.id] = person;
    }
    return people;
  }

  static List<int> _order(
    Map<String, dynamic> json,
    String key,
    Iterable<int> movieIds,
  ) {
    final order = (json[key] as List<dynamic>).cast<int>().toList(
      growable: false,
    );
    if (order.length != movieIds.length ||
        !order.toSet().containsAll(movieIds)) {
      throw FormatException('$key must list every movie exactly once');
    }
    return order;
  }

  static OpenMovie _openMovie(
    TmdbMovieDetails details,
    Map<String, dynamic> open,
  ) {
    final directors = [
      for (final credit in details.crew)
        if (credit.job == 'Director') credit.name,
    ];
    if (directors.isEmpty) {
      throw FormatException('${details.title} has no director');
    }
    return OpenMovie(
      tmdbId: details.id,
      title: details.title,
      year: open['year'] as int,
      directedBy: directors.join(', '),
      attribution: open['attribution'] as String,
      license: ContentLicense.fromJson(parseJsonObject(open['license'])),
      sourceUrl: parseAbsoluteUrl(open['sourcePageUrl'] as String),
      posterPath: details.posterPath,
      stillPath: details.backdropPath,
    );
  }

  static List<MovieSource> _sources(Map<String, dynamic> open) {
    final slug = open['slug'] as String;
    final sources = parseJsonList(
      open['streams'],
      (stream) => _source(slug, open, stream),
    );
    if (sources.isEmpty) throw FormatException('$slug has no streams');
    return sources;
  }

  /// Goes through [MovieSource.fromJson] so bundled streams pass the same
  /// validation as sources from the API.
  static MovieSource _source(
    String slug,
    Map<String, dynamic> open,
    Map<String, dynamic> stream,
  ) {
    final quality = stream['quality'] as String;
    return MovieSource.fromJson({
      'id': '$_providerId.$slug-$quality',
      'providerName': providerName,
      'kind': 'direct',
      'url': stream['url'],
      'quality': quality,
      'mimeType': stream['mimeType'],
      'codecs': stream['codecs'],
      'sizeBytes': stream['sizeBytes'],
      'license': open['license'],
      'attribution': open['attribution'],
      'sourcePageUrl': open['sourcePageUrl'],
    });
  }
}
