import '../core/error/app_failure.dart';
import 'app_localizations.dart';

/// Failure copy in the user's language.
extension FailureText on AppLocalizations {
  String failure(AppFailure failure) => switch (failure) {
    NetworkFailure() => failureNetwork,
    TimeoutFailure() => failureTimeout,
    ServerFailure() => failureServer,
    ForbiddenFailure() => failureForbidden,
    NotFoundFailure(message: NotFoundFailure.movieMessage) =>
      failureMovieNotFound,
    NotFoundFailure(message: NotFoundFailure.personMessage) =>
      failurePersonNotFound,
    NotFoundFailure() => failureNotFound,
    ValidationFailure() => failureValidation,
    ParsingFailure() => failureParsing,
    PlaybackFailure(:final problem) => switch (problem) {
      PlaybackProblem.noSource => playerErrorNoSource,
      PlaybackProblem.noAddress => playerErrorNoUrl,
      PlaybackProblem.neverStarted => playerErrorNeverStarted,
    },
    UnknownFailure() => failureUnknown,
  };
}
