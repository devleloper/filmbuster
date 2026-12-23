import '../../core/error/app_failure.dart';
import '../../domain/models/tmdb_movie.dart';
import '../../domain/models/tmdb_person_details.dart';
import '../../domain/repositories/person_repository.dart';
import 'bundled_catalog.dart';

/// People have local ids; a filmography is the bundled titles that credit
/// the person.
class DemoPersonRepository implements PersonRepository {
  /// [languageCode] is asked on every read, so texts follow a language
  /// change without a restart.
  const DemoPersonRepository(
    this._catalog, {
    String Function() languageCode = _english,
  }) : _languageCode = languageCode;

  final BundledCatalog _catalog;
  final String Function() _languageCode;

  static String _english() => 'en';

  @override
  Future<TmdbPersonDetails> getDetails(int personId) async {
    final person = (await _catalog.load()).people[personId];
    if (person == null) {
      throw const NotFoundFailure(message: NotFoundFailure.personMessage);
    }
    return person;
  }

  @override
  Future<List<TmdbMovie>> getMovies(int personId) async {
    final catalog = await _catalog.load();
    if (!catalog.people.containsKey(personId)) {
      throw const NotFoundFailure(message: NotFoundFailure.personMessage);
    }
    final languageCode = _languageCode();
    return [
      for (final id in catalog.order)
        if (catalog.movie(id, languageCode: languageCode) case final movie?
            when movie.credits.any((credit) => credit.id == personId))
          movie.toSummary(),
    ];
  }
}
