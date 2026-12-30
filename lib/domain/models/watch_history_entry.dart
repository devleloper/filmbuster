import 'package:equatable/equatable.dart';

import 'tmdb_movie.dart';

/// A recently watched movie with its saved playback position and runtime.
class WatchHistoryEntry extends Equatable {
  const WatchHistoryEntry({
    required this.movie,
    required this.positionMs,
    required this.durationMs,
    required this.updatedAtMs,
  });

  final TmdbMovie movie;
  final int positionMs;
  final int durationMs;
  final int updatedAtMs;

  Duration get position => Duration(milliseconds: positionMs);
  Duration get duration => Duration(milliseconds: durationMs);

  double get progress =>
      durationMs > 0 ? (positionMs / durationMs).clamp(0.0, 1.0) : 0.0;

  static WatchHistoryEntry? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final movieRaw = raw['movie'];
    final pos = raw['positionMs'];
    final dur = raw['durationMs'];
    final updated = raw['updatedAtMs'];
    if (movieRaw is! Map<String, dynamic> ||
        pos is! num ||
        dur is! num ||
        updated is! num) {
      return null;
    }
    try {
      return WatchHistoryEntry(
        movie: TmdbMovie.fromJson(movieRaw),
        positionMs: pos.toInt().clamp(0, 1 << 50),
        durationMs: dur.toInt().clamp(0, 1 << 50),
        updatedAtMs: updated.toInt(),
      );
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
    'movie': movie.toJson(),
    'positionMs': positionMs,
    'durationMs': durationMs,
    'updatedAtMs': updatedAtMs,
  };

  @override
  List<Object?> get props => [movie, positionMs, durationMs, updatedAtMs];
}
