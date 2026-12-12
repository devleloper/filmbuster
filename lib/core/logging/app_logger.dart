import 'package:flutter/foundation.dart';

import 'log_buffer.dart';

/// A tagged logger. Debug builds print every line; every build keeps the
/// recent lines in [recent] so a user can hand them over from About.
class AppLogger {
  const AppLogger(this._tag);

  final String _tag;

  static final LogBuffer recent = LogBuffer(capacity: 300);

  /// Caps a recorded stack trace so one deep stack cannot crowd out the rest
  /// of [recent].
  static const int _stackFrames = 30;

  static final RegExp _urlQuery = RegExp(r'(https?://[^\s?#]+)\?[^\s#]*');
  static final RegExp _urlUserInfo = RegExp(r'(https?://)[^/\s@]+@');

  void debug(String message) => _write(message);

  void warn(String message) => _write('WARN $message');

  void error(String message, [Object? error, StackTrace? stackTrace]) =>
      _writeError(message, error, stackTrace, print: kDebugMode);

  /// Keeps an error in [recent] without printing it, for an error whose
  /// report is printed elsewhere.
  void record(String message, [Object? error, StackTrace? stackTrace]) =>
      _writeError(message, error, stackTrace, print: false);

  void _writeError(
    String message,
    Object? error,
    StackTrace? stackTrace, {
    required bool print,
  }) {
    _write('ERROR $message${error == null ? '' : ' — $error'}', print: print);
    if (stackTrace != null) _writeStack(stackTrace, print: print);
  }

  void _write(String message, {bool print = kDebugMode}) {
    final line = '[$_tag] ${_redactUrls(message)}';
    recent.add('${DateTime.now().toUtc().toIso8601String()} $line');
    if (print) debugPrint(line);
  }

  void _writeStack(StackTrace stackTrace, {required bool print}) {
    final frames = '$stackTrace'.trimRight().split('\n');
    recent.add(_redactUrls(frames.take(_stackFrames).join('\n')));
    if (print) debugPrint('$stackTrace');
  }

  /// [url] without its credentials or query, which may carry tokens or secrets.
  static String redactUrl(String url) => _redactUrls(url);

  static String _redactUrls(String text) => text
      .replaceAllMapped(_urlUserInfo, (match) => '${match[1]}<redacted>@')
      .replaceAllMapped(_urlQuery, (match) => '${match[1]}?<redacted>');
}
