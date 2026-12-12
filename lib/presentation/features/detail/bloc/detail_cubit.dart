import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../domain/models/app_mode.dart';
import '../../../../domain/models/movie_source.dart';
import '../../../../domain/models/tmdb_movie_details.dart';
import '../../../../domain/models/watch_providers.dart';
import '../../../../domain/repositories/app_preferences.dart';
import '../../../../domain/repositories/cinema_repository.dart';
import '../../../../domain/repositories/movie_repository.dart';
import '../../../../domain/repositories/movie_sources_repository.dart';
import '../../../theme/app_durations.dart';

part 'detail_state.dart';

/// Loads a movie and, concurrently, its playable sources, saved playback
/// position, and (in Cinema mode when no playable source exists) legal watch
/// providers.
class DetailCubit extends Cubit<DetailState> {
  /// [isPlayable] keeps only the sources this platform can play; without
  /// it every source is kept.
  DetailCubit(
    this._movies,
    this._sources,
    this._tmdbId, {
    bool Function(MovieSource source)? isPlayable,
    CinemaRepository? cinemaRepository,
    AppPreferences? preferences,
    AppMode mode = AppMode.demo,
    String initialRegion = 'US',
  }) : _isPlayable = isPlayable ?? _playsAll,
       _cinemaRepository = cinemaRepository,
       _preferences = preferences,
       _mode = mode,
       _watchRegion = initialRegion,
       super(const DetailLoading());

  static const _log = AppLogger('Detail');
  static const double _maxResumeFraction = 0.95;

  final MovieRepository _movies;
  final MovieSourcesRepository _sources;
  final int _tmdbId;
  final bool Function(MovieSource source) _isPlayable;
  final CinemaRepository? _cinemaRepository;
  final AppPreferences? _preferences;
  final AppMode _mode;
  String _watchRegion;

  static bool _playsAll(MovieSource _) => true;

  /// Bumped by every load, so an answer to an older request is dropped.
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    emit(const DetailLoading());
    final sourcesFuture = _fetchSources();
    final savedFuture = _loadSavedPosition();

    final TmdbMovieDetails detail;
    try {
      detail = await _movies.getDetails(_tmdbId);
      if (isClosed || generation != _generation) return;
      final saved = _normalizeSavedPosition(await savedFuture, detail.runtime);
      if (isClosed || generation != _generation) return;
      emit(
        DetailSuccess(detail, savedPosition: saved, watchRegion: _watchRegion),
      );
    } catch (error, stackTrace) {
      if (isClosed || generation != _generation) return;
      emit(DetailFailure(error.toAppFailure(stackTrace)));
      return;
    }

    final status = await sourcesFuture;
    _emitSources(generation, status);

    if (status is SourcesLoaded &&
        status.playable.isEmpty &&
        _cinemaRepository != null) {
      await _loadWatchProviders(generation);
    }
  }

  Future<void> retrySources() async {
    if (state is! DetailSuccess) return;
    final generation = ++_generation;
    _emitSources(generation, const SourcesLoading());
    final status = await _fetchSources();
    _emitSources(generation, status);
    if (status is SourcesLoaded &&
        status.playable.isEmpty &&
        _cinemaRepository != null) {
      await _loadWatchProviders(generation);
    }
  }

  Future<void> retryWatchProviders() async {
    if (state is! DetailSuccess || _cinemaRepository == null) return;
    final generation = ++_generation;
    await _loadWatchProviders(generation);
  }

  Future<void> changeWatchRegion(String region) async {
    if (state is! DetailSuccess || _cinemaRepository == null) return;
    _watchRegion = region.toUpperCase();
    final generation = ++_generation;
    final current = state;
    if (current is DetailSuccess) {
      emit(current.copyWith(watchRegion: _watchRegion));
    }
    await _loadWatchProviders(generation);
  }

  Future<void> refreshSavedPosition() async {
    final current = state;
    if (isClosed || current is! DetailSuccess) return;
    final saved = _normalizeSavedPosition(
      await _loadSavedPosition(),
      current.detail.runtime,
    );
    if (isClosed) return;
    final latest = state;
    if (latest is DetailSuccess) {
      emit(
        latest.copyWith(
          savedPosition: saved,
          clearSavedPosition: saved == null,
        ),
      );
    }
  }

  Future<void> _loadWatchProviders(int generation) async {
    final cinema = _cinemaRepository;
    if (cinema == null) return;
    _emitWatchProviders(generation, const WatchProvidersLoading());
    try {
      final result = await cinema.getWatchProviders(
        _tmdbId,
        region: _watchRegion,
      );
      _emitWatchProviders(generation, WatchProvidersLoaded(result));
    } catch (error, stackTrace) {
      final failure = error.toAppFailure(stackTrace);
      _log.warn('watch providers for $_tmdbId failed: ${failure.message}');
      _emitWatchProviders(generation, WatchProvidersFailed(failure));
    }
  }

  Future<SourcesStatus> _fetchSources() async {
    try {
      final list = await _sources.getSources(_tmdbId);
      final playable = list.results.where(_isPlayable).toList(growable: false);
      return SourcesLoaded(playable: playable, partial: list.partial);
    } catch (error, stackTrace) {
      final failure = error.toAppFailure(stackTrace);
      _log.warn('sources for $_tmdbId failed: ${failure.message}');
      return SourcesFailed(failure);
    }
  }

  Future<Duration?> _loadSavedPosition() async {
    final preferences = _preferences;
    if (preferences == null) return null;
    try {
      return await preferences.playbackPosition(_mode, _tmdbId);
    } catch (_) {
      return null;
    }
  }

  static Duration? _normalizeSavedPosition(Duration? saved, int? runtimeMin) {
    if (saved == null || saved < AppDurations.resumeThreshold) return null;
    if (runtimeMin != null && runtimeMin > 0) {
      final totalSeconds = runtimeMin * 60;
      if (saved.inSeconds / totalSeconds >= _maxResumeFraction) return null;
    }
    return saved;
  }

  void _emitSources(int generation, SourcesStatus status) {
    final current = state;
    if (isClosed || generation != _generation || current is! DetailSuccess) {
      return;
    }
    emit(current.copyWithSources(status));
  }

  void _emitWatchProviders(int generation, WatchProvidersStatus status) {
    final current = state;
    if (isClosed || generation != _generation || current is! DetailSuccess) {
      return;
    }
    emit(current.copyWith(watchProviders: status));
  }
}
