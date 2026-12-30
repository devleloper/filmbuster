import '../../../../domain/models/player_source.dart';

/// What the viewer asks of the player through its controls.
abstract interface class PlayerCommands {
  void back();

  /// Loads the source again after playback failed.
  void retry();

  void togglePlayPause();

  void seekTo(Duration target);

  /// Skips [seconds] forward, or back when negative.
  void seekBy(int seconds);

  void selectQuality(PlayerSource source);

  /// Sets a server-side bitrate cap in bits/sec, or `null` for Auto.
  void selectMaxBitrate(int? maxBitrate);

  void selectAudioTrack(String id);

  /// Shows the subtitle track [id], or turns subtitles off when it is null.
  void selectSubtitleTrack(String? id);

  /// Zooms the video until it covers the window, or fits it back.
  void setFillsScreen(bool fillsScreen);

  void toggleFullscreen();

  void adjustVolume(double delta);

  void toggleMute();

  void enterVr();

  void enterPip();

  void toggleAmbientBlur() {}

  void openAirPlay() {}
}
