import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../domain/models/app_mode.dart';
import '../../domain/models/favorite_entry.dart';
import '../../domain/models/tmdb_movie.dart';
import '../../domain/models/watch_history_entry.dart';
import '../../domain/repositories/app_preferences.dart';

/// Holds reactive user preferences (language, showcase autoplay, reduced
/// motion) plus mode-isolated Favorites and Watch History lists.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController({
    required AppPreferences preferences,
    AppMode initialMode = AppMode.demo,
  }) : _preferences = preferences,
       _mode = initialMode;

  static const int _maxHistoryItems = 50;

  final AppPreferences _preferences;
  AppMode _mode;
  int _modeLoadGeneration = 0;

  String? _localeCode;
  bool _autoplayShowcase = true;
  bool _reduceMotion = false;
  List<FavoriteEntry> _favorites = const [];
  List<WatchHistoryEntry> _watchHistory = const [];

  AppMode get mode => _mode;

  /// Explicit locale code (`'en'` or `'ru'`), or `null` for system default.
  String? get localeCode => _localeCode;

  Locale? get locale => _localeCode == null ? null : Locale(_localeCode!);

  bool get autoplayShowcase => _autoplayShowcase;

  bool get reduceMotion => _reduceMotion;

  List<FavoriteEntry> get favorites => _favorites;

  List<WatchHistoryEntry> get watchHistory => _watchHistory;

  bool isFavorite(int movieId) =>
      _favorites.any((entry) => entry.movie.id == movieId);

  Future<void> initialize({AppMode? mode}) async {
    if (mode != null) _mode = mode;
    if (_preferences case final UserSettingsPreferences prefs) {
      try {
        _localeCode = await prefs.localeCode();
        _autoplayShowcase = await prefs.autoplayShowcase();
        _reduceMotion = await prefs.reduceMotion();
      } catch (_) {
        // Keep safe defaults when storage is unavailable.
      }
    }
    await _loadModeLists();
    notifyListeners();
  }

  Future<void> setMode(AppMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    final gen = ++_modeLoadGeneration;
    await _loadModeLists(generation: gen);
    if (gen != _modeLoadGeneration) return;
    notifyListeners();
  }

  Future<void> setLocaleCode(String? code) async {
    final normalized = code == 'en' || code == 'ru' ? code : null;
    if (_localeCode == normalized) return;
    _localeCode = normalized;
    notifyListeners();
    if (_preferences case final UserSettingsPreferences prefs) {
      unawaited(prefs.setLocaleCode(normalized).catchError((Object _) {}));
    }
  }

  Future<void> setAutoplayShowcase(bool enabled) async {
    if (_autoplayShowcase == enabled) return;
    _autoplayShowcase = enabled;
    notifyListeners();
    if (_preferences case final UserSettingsPreferences prefs) {
      unawaited(prefs.setAutoplayShowcase(enabled).catchError((Object _) {}));
    }
  }

  Future<void> setReduceMotion(bool enabled) async {
    if (_reduceMotion == enabled) return;
    _reduceMotion = enabled;
    notifyListeners();
    if (_preferences case final UserSettingsPreferences prefs) {
      unawaited(prefs.setReduceMotion(enabled).catchError((Object _) {}));
    }
  }

  /// Toggles [movie] in the current mode's favorites and returns `true` if
  /// added, `false` if removed.
  bool toggleFavorite(TmdbMovie movie) {
    final exists = isFavorite(movie.id);
    if (exists) {
      _favorites = List<FavoriteEntry>.unmodifiable(
        _favorites.where((entry) => entry.movie.id != movie.id),
      );
    } else {
      _favorites = List<FavoriteEntry>.unmodifiable([
        FavoriteEntry(
          movie: movie,
          addedAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
        ..._favorites,
      ]);
    }
    notifyListeners();
    if (_preferences case final FavoritesPreferences prefs) {
      unawaited(
        prefs.saveFavorites(_mode, _favorites).catchError((Object _) {}),
      );
    }
    return !exists;
  }

  /// Records watch progress for [movie] in the current mode's history.
  void recordWatchProgress({
    required TmdbMovie movie,
    required Duration position,
    required Duration duration,
  }) {
    final next = <WatchHistoryEntry>[
      WatchHistoryEntry(
        movie: movie,
        positionMs: position.inMilliseconds,
        durationMs: duration.inMilliseconds,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
      for (final item in _watchHistory)
        if (item.movie.id != movie.id) item,
    ];
    if (next.length > _maxHistoryItems) {
      next.removeRange(_maxHistoryItems, next.length);
    }
    _watchHistory = List<WatchHistoryEntry>.unmodifiable(next);
    notifyListeners();
    if (_preferences case final WatchHistoryPreferences prefs) {
      unawaited(
        prefs.saveWatchHistory(_mode, _watchHistory).catchError((Object _) {}),
      );
    }
  }

  Future<void> removeWatchHistory(int movieId) async {
    _watchHistory = List<WatchHistoryEntry>.unmodifiable(
      _watchHistory.where((entry) => entry.movie.id != movieId),
    );
    notifyListeners();
    if (_preferences case final WatchHistoryPreferences prefs) {
      unawaited(
        prefs.saveWatchHistory(_mode, _watchHistory).catchError((Object _) {}),
      );
    }
    unawaited(
      _preferences
          .clearPlaybackPosition(_mode, movieId)
          .catchError((Object _) {}),
    );
  }

  Future<void> clearWatchHistory() async {
    final ids = [for (final entry in _watchHistory) entry.movie.id];
    _watchHistory = const [];
    notifyListeners();
    if (_preferences case final WatchHistoryPreferences prefs) {
      unawaited(
        prefs.saveWatchHistory(_mode, const []).catchError((Object _) {}),
      );
    }
    for (final id in ids) {
      unawaited(
        _preferences.clearPlaybackPosition(_mode, id).catchError((Object _) {}),
      );
    }
  }

  Future<void> _loadModeLists({int? generation}) async {
    final targetMode = _mode;
    List<FavoriteEntry> nextFavorites = const [];
    if (_preferences case final FavoritesPreferences prefs) {
      try {
        final loaded = List<FavoriteEntry>.of(await prefs.favorites(targetMode))
          ..sort((a, b) => b.addedAtMs.compareTo(a.addedAtMs));
        nextFavorites = List<FavoriteEntry>.unmodifiable(loaded);
      } catch (_) {
        nextFavorites = const [];
      }
    }
    if (generation != null && generation != _modeLoadGeneration) return;
    _favorites = nextFavorites;

    List<WatchHistoryEntry> nextHistory = const [];
    if (_preferences case final WatchHistoryPreferences prefs) {
      try {
        final loaded = List<WatchHistoryEntry>.of(
          await prefs.watchHistory(targetMode),
        )..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
        nextHistory = List<WatchHistoryEntry>.unmodifiable(loaded);
      } catch (_) {
        nextHistory = const [];
      }
    }
    if (generation != null && generation != _modeLoadGeneration) return;
    _watchHistory = nextHistory;
  }
}
