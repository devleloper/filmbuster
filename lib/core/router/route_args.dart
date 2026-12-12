import 'package:equatable/equatable.dart';

import '../../domain/models/playback_session.dart';
import '../../domain/models/player_source.dart';

class PlayerRouteArgs extends Equatable {
  const PlayerRouteArgs({
    required this.source,
    this.sources = const [],
    this.movieTitle,
    this.artworkPath,
    this.movieId,
    this.sourceId,
    this.initialPosition,
    this.isServerStream = false,
    this.subtitles = const [],
  });

  final PlayerSource source;

  /// Every playable source of the movie, offered as quality options.
  final List<PlayerSource> sources;

  final String? movieTitle;

  /// The movie's backdrop or poster, shown while the viewer seeks.
  final String? artworkPath;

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
    movieTitle,
    artworkPath,
    movieId,
    sourceId,
    initialPosition,
    isServerStream,
    subtitles,
  ];
}
