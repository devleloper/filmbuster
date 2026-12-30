import 'package:equatable/equatable.dart';

/// A single spoiler-free trivia or production fact shown while a movie loads.
class MovieFact extends Equatable {
  const MovieFact({required this.text, required this.source});

  factory MovieFact.fromJson(Map<String, Object?> json) {
    final rawText = json['text'];
    if (rawText is! String || rawText.trim().isEmpty) {
      throw const FormatException('MovieFact.text must be a non-empty string');
    }
    final rawSource = json['source'];
    final source = rawSource is String && rawSource.trim().isNotEmpty
        ? rawSource.trim()
        : 'tmdb';
    return MovieFact(text: rawText.trim(), source: source);
  }

  final String text;

  /// One of `kinopoisk`, `imdb`, `wikipedia`, or `tmdb`.
  final String source;

  @override
  List<Object?> get props => [text, source];
}
