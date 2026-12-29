import '../models/app_mode.dart';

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

/// Tracks whether the stored mode came from an explicit user choice or a
/// default, so one-time mode migrations do not overwrite user preferences.
abstract interface class ModePreferenceMetadata {
  /// Raw stored mode, or `null` when unset or invalid.
  Future<AppMode?> rawStoredMode();

  /// Whether the stored mode was picked explicitly by the user.
  Future<bool> isModeExplicit();

  /// Saves [mode] together with whether the user picked it explicitly.
  Future<void> setModeChoice(AppMode mode, {required bool explicit});

  /// Schema version for default-mode migrations.
  Future<int> modeMigrationVersion();

  Future<void> setModeMigrationVersion(int version);
}
