part of 'detail_cubit.dart';

sealed class DetailState extends Equatable {
  const DetailState();

  @override
  List<Object?> get props => const [];
}

class DetailLoading extends DetailState {
  const DetailLoading();
}

class DetailSuccess extends DetailState {
  const DetailSuccess(
    this.detail, {
    this.sources = const SourcesLoading(),
    this.savedPosition,
    this.watchProviders = const WatchProvidersHidden(),
    this.watchRegion = 'US',
  });

  final TmdbMovieDetails detail;
  final SourcesStatus sources;
  final Duration? savedPosition;
  final WatchProvidersStatus watchProviders;
  final String watchRegion;

  bool get hasResumePosition =>
      savedPosition != null && savedPosition! >= AppDurations.resumeThreshold;

  DetailSuccess copyWithSources(SourcesStatus sources) =>
      copyWith(sources: sources);

  DetailSuccess copyWith({
    SourcesStatus? sources,
    Duration? savedPosition,
    bool clearSavedPosition = false,
    WatchProvidersStatus? watchProviders,
    String? watchRegion,
  }) => DetailSuccess(
    detail,
    sources: sources ?? this.sources,
    savedPosition: clearSavedPosition
        ? null
        : (savedPosition ?? this.savedPosition),
    watchProviders: watchProviders ?? this.watchProviders,
    watchRegion: watchRegion ?? this.watchRegion,
  );

  @override
  List<Object?> get props => [
    detail,
    sources,
    savedPosition,
    watchProviders,
    watchRegion,
  ];
}

class DetailFailure extends DetailState {
  const DetailFailure(this.failure);

  final AppFailure failure;

  String get message => failure.message;

  @override
  List<Object?> get props => [failure];
}

/// Playable sources of the movie shown in [DetailSuccess].
sealed class SourcesStatus extends Equatable {
  const SourcesStatus();

  @override
  List<Object?> get props => const [];
}

class SourcesLoading extends SourcesStatus {
  const SourcesLoading();
}

class SourcesLoaded extends SourcesStatus {
  const SourcesLoaded({this.playable = const [], this.partial = false});

  /// Sources this platform can play, best first.
  final List<MovieSource> playable;

  /// A provider failed, so [playable] may be incomplete.
  final bool partial;

  /// The source Play opens; null hides Play.
  MovieSource? get first => playable.firstOrNull;

  /// Nothing to play, but a retry may find something.
  bool get canRetry => playable.isEmpty && partial;

  @override
  List<Object?> get props => [playable, partial];
}

class SourcesFailed extends SourcesStatus {
  const SourcesFailed(this.failure);

  final AppFailure failure;

  @override
  List<Object?> get props => [failure];
}

/// Legal watch-provider availability shown in Cinema mode when no playable
/// source exists for the title.
sealed class WatchProvidersStatus extends Equatable {
  const WatchProvidersStatus();

  @override
  List<Object?> get props => const [];
}

class WatchProvidersHidden extends WatchProvidersStatus {
  const WatchProvidersHidden();
}

class WatchProvidersLoading extends WatchProvidersStatus {
  const WatchProvidersLoading();
}

class WatchProvidersLoaded extends WatchProvidersStatus {
  const WatchProvidersLoaded(this.result);

  final WatchProviderResult result;

  @override
  List<Object?> get props => [result];
}

class WatchProvidersFailed extends WatchProvidersStatus {
  const WatchProvidersFailed(this.failure);

  final AppFailure failure;

  @override
  List<Object?> get props => [failure];
}
