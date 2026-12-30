import '../models/app_mode.dart';
import '../models/favorite_entry.dart';
import '../models/watch_history_entry.dart';

/// Choices the viewer makes at runtime and that survive a restart.
abstract interface class AppPreferences {
  /// The selected mode, [AppMode.demo] until the viewer picks another.
  Future<AppMode> mode();

  Future<void> setMode(AppMode mode);

  /// The id of the Cinema consent text the viewer accepted, `null` if none.
  Future<String?> acceptedConsentVersion();

  Future<void> setAcceptedConsentVersion(String version);

  /// The address of the viewer's Filmbuster server, `null` until one is set.
  Future<Uri?> serverAddress();

  /// Throws an [ArgumentError] unless [address] is an absolute `http` or
  /// `https` URL with a host and without credentials, query or fragment.
  Future<void> setServerAddress(Uri address);

  /// Where playback of [movieId] stopped in [mode], `null` if nothing is
  /// saved. Each mode keeps its own positions.
  Future<Duration?> playbackPosition(AppMode mode, int movieId);

  Future<void> setPlaybackPosition(
    AppMode mode,
    int movieId,
    Duration position,
  );

  Future<void> clearPlaybackPosition(AppMode mode, int movieId);
}

/// Optional mode preference metadata used to migrate legacy implicit defaults
/// to Cinema mode once while strictly preserving explicit user choices.
abstract interface class ModePreferenceMetadata {
  /// Raw stored mode, or `null` when absent or corrupted.
  Future<AppMode?> rawStoredMode();

  /// Whether the stored mode was explicitly chosen by the user.
  Future<bool> isModeExplicit();

  /// Persists the mode and records whether it was an explicit user choice.
  Future<void> setModeChoice(AppMode mode, {required bool explicit});

  /// Schema version of completed default-mode migrations (`0` if none).
  Future<int> modeMigrationVersion();

  Future<void> setModeMigrationVersion(int version);
}

/// Optional batch lookup for playback positions (Interface Segregation).
/// Avoids N+1 platform-channel calls when populating the Home screen.
abstract interface class BatchPlaybackPreferences {
  Future<Map<int, Duration>> playbackPositions(
    AppMode mode,
    Iterable<int> movieIds,
  );
}

/// Optional search history persistence (Interface Segregation).
abstract interface class SearchHistoryPreferences {
  Future<List<String>> searchHistory();

  Future<void> addSearchHistory(String query);

  Future<void> clearSearchHistory();
}

/// Optional favorites persistence, isolated per [AppMode].
abstract interface class FavoritesPreferences {
  Future<List<FavoriteEntry>> favorites(AppMode mode);

  Future<void> saveFavorites(AppMode mode, List<FavoriteEntry> entries);
}

/// Optional watch history persistence, isolated per [AppMode].
abstract interface class WatchHistoryPreferences {
  Future<List<WatchHistoryEntry>> watchHistory(AppMode mode);

  Future<void> saveWatchHistory(AppMode mode, List<WatchHistoryEntry> entries);
}

/// Optional user settings persistence (language, showcase autoplay, motion).
abstract interface class UserSettingsPreferences {
  Future<String?> localeCode();

  Future<void> setLocaleCode(String? code);

  Future<bool> autoplayShowcase();

  Future<void> setAutoplayShowcase(bool enabled);

  Future<bool> reduceMotion();

  Future<void> setReduceMotion(bool enabled);
}
