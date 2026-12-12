import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../domain/models/app_mode.dart';
import '../../../../domain/models/tmdb_movie.dart';
import '../../../../domain/repositories/app_preferences.dart';
import '../../../../domain/repositories/movie_repository.dart';
import '../../../theme/app_durations.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit(
    this._movies, {
    AppPreferences? preferences,
    AppMode mode = AppMode.demo,
  }) : _preferences = preferences,
       _mode = mode,
       super(const HomeLoading());

  static const int _fallbackRuntimeSeconds = 90 * 60;

  final MovieRepository _movies;
  final AppPreferences? _preferences;
  final AppMode _mode;

  /// Bumped by every refresh, so a slow answer to an older request never
  /// replaces a newer one.
  int _generation = 0;

  Future<void> load() async {
    emit(const HomeLoading());
    await refresh();
  }

  /// Fetches the catalogue again while the current content stays on screen.
  Future<void> refresh() async {
    final generation = ++_generation;
    try {
      final [popular, topRated, trending] = await Future.wait([
        _movies.getPopular(),
        _movies.getTopRated(),
        _movies.getTrending(),
      ]);
      if (isClosed || generation != _generation) return;
      if (popular.isEmpty && topRated.isEmpty && trending.isEmpty) {
        emit(const HomeEmpty());
      } else {
        final (continueWatching, progress) = await _loadContinueWatching([
          ...trending,
          ...popular,
          ...topRated,
        ]);
        if (isClosed || generation != _generation) return;
        emit(
          HomeSuccess(
            popular: popular,
            topRated: topRated,
            trending: trending,
            continueWatching: continueWatching,
            watchProgress: progress,
          ),
        );
      }
    } catch (error, stackTrace) {
      if (isClosed || generation != _generation) return;
      emit(HomeFailure(error.toAppFailure(stackTrace)));
    }
  }

  Future<(List<TmdbMovie>, Map<int, double>)> _loadContinueWatching(
    List<TmdbMovie> candidates,
  ) async {
    final preferences = _preferences;
    if (preferences == null) {
      return (const <TmdbMovie>[], const <int, double>{});
    }

    final seen = <int>{};
    final unique = <TmdbMovie>[];
    for (final movie in candidates) {
      if (seen.add(movie.id)) unique.add(movie);
    }

    final movies = <TmdbMovie>[];
    final progress = <int, double>{};
    for (final movie in unique) {
      try {
        final saved = await preferences.playbackPosition(_mode, movie.id);
        if (saved == null || saved < AppDurations.resumeThreshold) continue;
        final fraction = (saved.inSeconds / _fallbackRuntimeSeconds).clamp(
          0.05,
          0.90,
        );
        movies.add(movie);
        progress[movie.id] = fraction;
      } catch (_) {
        // Ignore unavailable platform storage (e.g. headless widget tests).
        break;
      }
    }
    return (
      List<TmdbMovie>.unmodifiable(movies),
      Map<int, double>.unmodifiable(progress),
    );
  }
}
