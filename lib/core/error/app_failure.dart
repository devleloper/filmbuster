/// Well-known RFC 9457 problem slugs returned by the Filmbuster API
/// (`urn:filmbuster:problem:<slug>`).
abstract final class ProblemTypes {
  static const String prefix = 'urn:filmbuster:problem:';

  static const String invalidParameter = 'invalid-parameter';
  static const String notFound = 'not-found';
  static const String methodNotAllowed = 'method-not-allowed';
  static const String rateLimited = 'rate-limited';
  static const String upstreamError = 'upstream-error';
  static const String upstreamBusy = 'upstream-busy';
  static const String upstreamTimeout = 'upstream-timeout';
  static const String sourcesUnavailable = 'sources-unavailable';
  static const String notReady = 'not-ready';
  static const String sourceLinkExpired = 'source-link-expired';
  static const String privateNetworkRequired = 'private-network-required';
  static const String sourceNotReady = 'source-not-ready';
}

/// A failure the UI can show; [message] is user-facing copy.
sealed class AppFailure implements Exception {
  const AppFailure(
    this.message, {
    this.cause,
    this.stackTrace,
    this.problemType,
    this.statusCode,
    this.retryAfter,
  });

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  /// RFC 9457 problem slug parsed from `urn:filmbuster:problem:<slug>`, if any.
  final String? problemType;

  /// HTTP status code that produced this failure, when applicable.
  final int? statusCode;

  /// Server-advised retry delay from `Retry-After`, when present.
  final Duration? retryAfter;

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkFailure extends AppFailure {
  const NetworkFailure({
    String? message,
    super.cause,
    super.stackTrace,
    super.problemType,
    super.statusCode,
    super.retryAfter,
  }) : super(
         message ??
             'Cannot connect to the server. Please check your connection.',
       );
}

class TimeoutFailure extends AppFailure {
  const TimeoutFailure({
    String? message,
    super.cause,
    super.stackTrace,
    super.problemType,
    super.statusCode,
    super.retryAfter,
  }) : super(
         message ?? 'Connection timeout. Please check your network and retry.',
       );
}

/// The server answered with a 5xx or 429 status.
class ServerFailure extends AppFailure {
  const ServerFailure({
    String? message,
    super.cause,
    super.stackTrace,
    super.problemType,
    super.statusCode,
    super.retryAfter,
  }) : super(message ?? 'Server error. Please try again later.');
}

/// The server refused the request with 403 (for example, private-network
/// allowlist or expired signed playback link).
class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure({
    String? message,
    super.cause,
    super.stackTrace,
    super.problemType,
    super.statusCode,
    super.retryAfter,
  }) : super(message ?? 'Access denied by the server.');
}

/// A 404, or nothing usable in the answer.
class NotFoundFailure extends AppFailure {
  const NotFoundFailure({
    String? message,
    super.cause,
    super.stackTrace,
    super.problemType,
    super.statusCode,
    super.retryAfter,
  }) : super(message ?? 'Not found.');

  static const movieMessage = 'Movie not found.';
  static const personMessage = 'Person not found.';
}

class ValidationFailure extends AppFailure {
  const ValidationFailure({
    String? message,
    super.cause,
    super.stackTrace,
    super.problemType,
    super.statusCode,
    super.retryAfter,
  }) : super(message ?? 'Invalid request. Please check the entered data.');
}

class ParsingFailure extends AppFailure {
  const ParsingFailure({
    String? message,
    super.cause,
    super.stackTrace,
    super.problemType,
    super.statusCode,
    super.retryAfter,
  }) : super(message ?? 'Unexpected response from the server.');
}

/// What keeps a film from starting.
enum PlaybackProblem { noSource, noAddress, neverStarted }

class PlaybackFailure extends AppFailure {
  const PlaybackFailure(this.problem) : super('The film could not be played.');

  final PlaybackProblem problem;

  @override
  String toString() => '$runtimeType: ${problem.name}';
}

class UnknownFailure extends AppFailure {
  const UnknownFailure({
    String? message,
    super.cause,
    super.stackTrace,
    super.problemType,
    super.statusCode,
    super.retryAfter,
  }) : super(message ?? 'Something went wrong. Please try again.');
}

extension ToAppFailure on Object {
  AppFailure toAppFailure([StackTrace? stackTrace]) => switch (this) {
    final AppFailure failure => failure,
    final error => UnknownFailure(cause: error, stackTrace: stackTrace),
  };
}
