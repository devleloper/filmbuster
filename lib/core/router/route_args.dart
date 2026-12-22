import 'package:equatable/equatable.dart';

import '../../domain/models/playback_session.dart';
import '../../domain/models/player_source.dart';
import '../../domain/models/tmdb_movie.dart';

class PlayerRouteArgs extends Equatable {
  const PlayerRouteArgs({
    required this.source,
    this.sources = const [],
    this.sourceSizes = const {},
    this.movieTitle,
    this.movie,
    this.movieId,
    this.sourceId,
    this.initialPosition,
    this.isServerStream = false,
    this.subtitles = const [],
  });

  final PlayerSource source;

  /// Every playable source of the movie, offered as quality options.
  final List<PlayerSource> sources;

  /// File sizes in bytes by the URL of the source, as far as they are known.
  final Map<String, int> sourceSizes;

  final String? movieTitle;

  /// The film itself, for its pictures, year and genre.
  final TmdbMovie? movie;

  /// TMDB movie id used for per-mode playback position persistence.
  final int? movieId;

  /// Server source identifier passed to `/api/v1/playback` for server streams.
  final String? sourceId;

  /// Saved position to resume from on playback start.
  final Duration? initialPosition;

  /// Whether playback opens and renews a server `/api/v1/playback` session.
  final bool isServerStream;

  /// External subtitle tracks associated with the source.
  final List<SubtitleTrackInfo> subtitles;

  @override
  List<Object?> get props => [
    source,
    sources,
    sourceSizes,
    movieTitle,
    movie,
    movieId,
    sourceId,
    initialPosition,
    isServerStream,
    subtitles,
  ];
}
