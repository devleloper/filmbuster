import 'app_localizations.dart';

/// Translates the English vocabulary that TMDB and the bundled catalogue use.
/// Terms outside it are shown as they came.
extension CatalogueTerms on AppLocalizations {
  /// A genre name.
  String genre(String name) => switch (name) {
    'Action' => genreAction,
    'Adventure' => genreAdventure,
    'Animation' => genreAnimation,
    'Comedy' => genreComedy,
    'Crime' => genreCrime,
    'Documentary' => genreDocumentary,
    'Drama' => genreDrama,
    'Family' => genreFamily,
    'Fantasy' => genreFantasy,
    'History' => genreHistory,
    'Horror' => genreHorror,
    'Music' => genreMusic,
    'Mystery' => genreMystery,
    'Romance' => genreRomance,
    'Science Fiction' => genreScienceFiction,
    'TV Movie' => genreTvMovie,
    'Thriller' => genreThriller,
    'War' => genreWar,
    'Western' => genreWestern,
    'Short' => genreShort,
    _ => name,
  };

  /// A crew member’s job.
  String job(String name) => switch (name) {
    'Director' => jobDirector,
    'Screenplay' => jobScreenplay,
    'Writer' => jobWriter,
    'Producer' => jobProducer,
    'Executive Producer' => jobExecutiveProducer,
    'Original Music Composer' => jobOriginalMusicComposer,
    'Director of Photography' => jobDirectorofPhotography,
    'Editor' => jobEditor,
    'Novel' => jobNovel,
    'Story' => jobStory,
    'Characters' => jobCharacters,
    _ => name,
  };

  /// The department a person is known for.
  String department(String name) => switch (name) {
    'Acting' => departmentActing,
    'Directing' => departmentDirecting,
    'Writing' => departmentWriting,
    'Production' => departmentProduction,
    'Sound' => departmentSound,
    'Camera' => departmentCamera,
    'Editing' => departmentEditing,
    _ => name,
  };
}
