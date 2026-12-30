import 'package:equatable/equatable.dart';

import 'tmdb_movie.dart';

/// A movie bookmarked by the viewer, with the timestamp it was saved.
class FavoriteEntry extends Equatable {
  const FavoriteEntry({required this.movie, required this.addedAtMs});

  final TmdbMovie movie;
  final int addedAtMs;

  static FavoriteEntry? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final movieRaw = raw['movie'];
    final addedAt = raw['addedAtMs'];
    if (movieRaw is! Map<String, dynamic> || addedAt is! num) return null;
    try {
      return FavoriteEntry(
        movie: TmdbMovie.fromJson(movieRaw),
        addedAtMs: addedAt.toInt(),
      );
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
    'movie': movie.toJson(),
    'addedAtMs': addedAtMs,
  };

  @override
  List<Object?> get props => [movie, addedAtMs];
}
