import 'package:media_kit_video/media_kit_video.dart';

import '../models/playback_status.dart';
import '../models/player_tracks.dart';

/// Plays one stream at a time. [statusChanges] and [trackChanges] outlive
/// [recreateAt]; calls carry no deadlines, the caller decides how long to wait.
abstract interface class PlaybackEngine {
  /// Render handle for the `Video` widget; changes with [generation].
  VideoController get controller;

  /// Counts [recreateAt] calls.
  int get generation;

  bool get isCreated;

  PlaybackStatus get status;

  /// Current output volume (`0.0..100.0`).
  double get volume;

  Stream<PlaybackStatus> get statusChanges;

  Stream<PlayerTracks> get trackChanges;

  /// Diagnostic stream of engine errors (such as expired signed URLs).
  Stream<String> get errorMessages;

  void create();

  Future<void> open(String url, {Duration start = Duration.zero});

  Future<void> seek(Duration target);

  Future<void> play();

  Future<void> pause();

  Future<void> setVolume(double volume);

  /// Takes the whole screen, on phones turned to landscape, or gives it back.
  Future<void> setFullscreen(bool fullscreen);

  Future<void> selectAudioTrack(String id);

  /// Shows the subtitle track [id], or none when [id] is null.
  Future<void> selectSubtitleTrack(String? id);

  /// Loads and selects an external subtitle track (for example WebVTT).
  Future<void> selectExternalSubtitleTrack(
    String uri, {
    String? title,
    String? language,
  });

  /// Makes the stream reconnect on network errors instead of ending
  /// playback. Applies once per player, after the first frames arrive.
  Future<void> hardenForStreaming();

  /// Replaces a player that stopped responding with a new one that opens
  /// [url] at [position]. Listeners get [PlaybackStatus.empty] before the
  /// new player's values.
  Future<void> recreateAt(String url, Duration position);

  Future<void> dispose();
}
