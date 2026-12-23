import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/l10n/app_localizations_en.dart';
import 'package:filmbuster/l10n/app_localizations_ru.dart';
import 'package:filmbuster/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

const _failures = <AppFailure>[
  NetworkFailure(),
  TimeoutFailure(),
  ServerFailure(),
  ForbiddenFailure(),
  NotFoundFailure(),
  NotFoundFailure(message: NotFoundFailure.movieMessage),
  NotFoundFailure(message: NotFoundFailure.personMessage),
  ValidationFailure(),
  ParsingFailure(),
  PlaybackFailure(PlaybackProblem.noSource),
  PlaybackFailure(PlaybackProblem.noAddress),
  PlaybackFailure(PlaybackProblem.neverStarted),
  UnknownFailure(),
];

void main() {
  final english = AppLocalizationsEn();
  final russian = AppLocalizationsRu();

  test('every failure has its own text', () {
    for (final l10n in [english, russian]) {
      expect(_failures.map(l10n.failure).toSet(), hasLength(_failures.length));
    }
  });

  test('failures are translated', () {
    for (final failure in _failures) {
      expect(
        russian.failure(failure),
        matches(RegExp('[а-яё]', caseSensitive: false)),
        reason: '$failure',
      );
    }
  });

  test(
    'a missing film, a missing person and any other 404 read differently',
    () {
      String notFound(String? message) =>
          english.failure(NotFoundFailure(message: message));

      expect(notFound(NotFoundFailure.movieMessage), 'Film not found.');
      expect(notFound(NotFoundFailure.personMessage), 'Person not found.');
      expect(notFound(null), 'Nothing was found here.');
      expect(notFound('no such route'), 'Nothing was found here.');
    },
  );

  test('technical details of a failure stay out of the text', () {
    const failure = ServerFailure(message: 'upstream-error 502');

    expect(english.failure(failure), 'Server error. Try again later.');
  });
}
