import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/server_address_validator.dart';
import '../../domain/models/app_mode.dart';
import '../../domain/models/favorite_entry.dart';
import '../../domain/models/watch_history_entry.dart';
import '../../domain/repositories/app_preferences.dart';

/// [AppPreferences] in the platform's key-value store. A stored value of the
/// wrong type or shape reads as if nothing were stored.
class AppPreferencesImpl
    implements
        AppPreferences,
        ModePreferenceMetadata,
        BatchPlaybackPreferences,
        SearchHistoryPreferences,
        FavoritesPreferences,
        WatchHistoryPreferences,
        UserSettingsPreferences {
  AppPreferencesImpl(this._store);

  final SharedPreferencesAsync _store;

  static const _modeKey = 'app.mode';
  static const _modeExplicitKey = 'app.mode_explicit';
  static const _modeMigrationVersionKey = 'app.mode_migration_version';
  static const _consentVersionKey = 'cinema.consent_version';
  static const _serverAddressKey = 'cinema.server_address';
  static const _searchHistoryKey = 'search.history';
  static const _localeCodeKey = 'settings.locale_code';
  static const _autoplayShowcaseKey = 'settings.autoplay_showcase';
  static const _reduceMotionKey = 'settings.reduce_motion';
  static const int _maxSearchHistory = 8;

  static String _favoritesKey(AppMode mode) => 'favorites.${mode.name}';
  static String _watchHistoryKey(AppMode mode) => 'watch_history.${mode.name}';

  static String _positionKey(AppMode mode, int movieId) =>
      'playback_position.${mode.name}.$movieId';

  @override
  Future<AppMode> mode() async => await rawStoredMode() ?? AppMode.demo;

  @override
  Future<AppMode?> rawStoredMode() async {
    final name = await _read<String>(_modeKey);
    return AppMode.values.asNameMap()[name];
  }

  @override
  Future<bool> isModeExplicit() async =>
      await _read<bool>(_modeExplicitKey) ?? false;

  @override
  Future<void> setMode(AppMode mode) => setModeChoice(mode, explicit: true);

  @override
  Future<void> setModeChoice(AppMode mode, {required bool explicit}) async {
    await _store.setString(_modeKey, mode.name);
    await _store.setBool(_modeExplicitKey, explicit);
  }

  @override
  Future<int> modeMigrationVersion() async =>
      await _read<int>(_modeMigrationVersionKey) ?? 0;

  @override
  Future<void> setModeMigrationVersion(int version) =>
      _store.setInt(_modeMigrationVersionKey, version);

  @override
  Future<String?> acceptedConsentVersion() => _read<String>(_consentVersionKey);

  @override
  Future<void> setAcceptedConsentVersion(String version) =>
      _store.setString(_consentVersionKey, version);

  @override
  Future<Uri?> serverAddress() async {
    final stored = await _read<String>(_serverAddressKey);
    final address = stored == null ? null : Uri.tryParse(stored);
    return address != null && _isServerAddress(address) ? address : null;
  }

  @override
  Future<void> setServerAddress(Uri address) async {
    if (!_isServerAddress(address)) {
      throw ArgumentError.value(
        address,
        'address',
        'must be an http or https URL with a host and without credentials, '
            'query or fragment',
      );
    }
    await _store.setString(_serverAddressKey, address.toString());
  }

  @override
  Future<Duration?> playbackPosition(AppMode mode, int movieId) async {
    final milliseconds = await _read<int>(_positionKey(mode, movieId));
    return milliseconds == null || milliseconds < 0
        ? null
        : Duration(milliseconds: milliseconds);
  }

  @override
  Future<void> setPlaybackPosition(
    AppMode mode,
    int movieId,
    Duration position,
  ) => _store.setInt(_positionKey(mode, movieId), position.inMilliseconds);

  @override
  Future<void> clearPlaybackPosition(AppMode mode, int movieId) =>
      _store.remove(_positionKey(mode, movieId));

  @override
  Future<Map<int, Duration>> playbackPositions(
    AppMode mode,
    Iterable<int> movieIds,
  ) async {
    final ids = movieIds.toSet();
    if (ids.isEmpty) return const {};
    final keyToId = <String, int>{
      for (final id in ids) _positionKey(mode, id): id,
    };
    final all = await _store.getAll(allowList: keyToId.keys.toSet());
    final result = <int, Duration>{};
    for (final entry in all.entries) {
      final id = keyToId[entry.key];
      final ms = entry.value;
      if (id != null && ms is int && ms >= 0) {
        result[id] = Duration(milliseconds: ms);
      }
    }
    return result;
  }

  @override
  Future<List<String>> searchHistory() async {
    final raw = await _store.getStringList(_searchHistoryKey);
    if (raw == null || raw.isEmpty) return const [];
    return List<String>.unmodifiable(raw);
  }

  @override
  Future<void> addSearchHistory(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final current = List<String>.of(await searchHistory());
    current.removeWhere((item) => item.toLowerCase() == trimmed.toLowerCase());
    current.insert(0, trimmed);
    if (current.length > _maxSearchHistory) {
      current.removeRange(_maxSearchHistory, current.length);
    }
    await _store.setStringList(_searchHistoryKey, current);
  }

  @override
  Future<void> clearSearchHistory() => _store.remove(_searchHistoryKey);

  @override
  Future<List<FavoriteEntry>> favorites(AppMode mode) async {
    final raw = await _read<String>(_favoritesKey(mode));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const [];
      return List<FavoriteEntry>.unmodifiable([
        for (final item in decoded) ?FavoriteEntry.tryFromJson(item),
      ]);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveFavorites(AppMode mode, List<FavoriteEntry> entries) =>
      _store.setString(
        _favoritesKey(mode),
        jsonEncode([for (final entry in entries) entry.toJson()]),
      );

  @override
  Future<List<WatchHistoryEntry>> watchHistory(AppMode mode) async {
    final raw = await _read<String>(_watchHistoryKey(mode));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const [];
      return List<WatchHistoryEntry>.unmodifiable([
        for (final item in decoded) ?WatchHistoryEntry.tryFromJson(item),
      ]);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveWatchHistory(
    AppMode mode,
    List<WatchHistoryEntry> entries,
  ) => _store.setString(
    _watchHistoryKey(mode),
    jsonEncode([for (final entry in entries) entry.toJson()]),
  );

  @override
  Future<String?> localeCode() async {
    final code = await _read<String>(_localeCodeKey);
    return code == 'en' || code == 'ru' ? code : null;
  }

  @override
  Future<void> setLocaleCode(String? code) => code == null
      ? _store.remove(_localeCodeKey)
      : _store.setString(_localeCodeKey, code);

  @override
  Future<bool> autoplayShowcase() async =>
      await _read<bool>(_autoplayShowcaseKey) ?? true;

  @override
  Future<void> setAutoplayShowcase(bool enabled) =>
      _store.setBool(_autoplayShowcaseKey, enabled);

  @override
  Future<bool> reduceMotion() async =>
      await _read<bool>(_reduceMotionKey) ?? false;

  @override
  Future<void> setReduceMotion(bool enabled) =>
      _store.setBool(_reduceMotionKey, enabled);

  /// Reads through `getAll`, because the typed getters throw on a value of
  /// another type.
  Future<T?> _read<T extends Object>(String key) async {
    final value = (await _store.getAll(allowList: {key}))[key];
    return value is T ? value : null;
  }

  static bool _isServerAddress(Uri address) =>
      ServerAddressValidator.validateUri(address) != null;
}
