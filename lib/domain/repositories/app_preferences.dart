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
