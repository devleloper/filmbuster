part of 'home_cubit.dart';

sealed class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => const [];
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeSuccess extends HomeState {
  const HomeSuccess({
    required this.popular,
    required this.topRated,
    required this.trending,
    this.continueWatching = const [],
    this.watchProgress = const {},
  });

  final List<TmdbMovie> popular;
  final List<TmdbMovie> topRated;
  final List<TmdbMovie> trending;

  /// Movies in the current mode with saved playback progress.
  final List<TmdbMovie> continueWatching;

  /// Fractional progress (`0.0..1.0`) keyed by TMDB movie id.
  final Map<int, double> watchProgress;

  @override
  List<Object?> get props => [
    popular,
    topRated,
    trending,
    continueWatching,
    watchProgress,
  ];
}

/// The catalogue answered, but every list was empty.
class HomeEmpty extends HomeState {
  const HomeEmpty();
}

class HomeFailure extends HomeState {
  const HomeFailure(this.failure);

  final AppFailure failure;

  String get message => failure.message;

  @override
  List<Object?> get props => [failure];
}
