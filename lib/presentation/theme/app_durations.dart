abstract final class AppDurations {
  static const Duration instant = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);

  /// Delay between consecutive items of a staggered entrance.
  static const Duration stagger = Duration(milliseconds: 50);

  /// One revolution of the loading spinner.
  static const Duration spinner = Duration(milliseconds: 1100);

  /// How long an error message stays on screen.
  static const Duration errorMessage = Duration(seconds: 4);

  /// Delay before transient loading or offline status indicators appear.
  static const Duration statusDelay = Duration(seconds: 1);

  /// Minimum saved playback position before offering Resume.
  static const Duration resumeThreshold = Duration(seconds: 5);

  /// Interval between periodic playback position saves.
  static const Duration positionSaveInterval = Duration(seconds: 10);

  /// Default retry delay when the server responds that a stream is not ready.
  static const Duration streamNotReadyRetry = Duration(seconds: 2);

  /// Upper bound on server-advised retry delays.
  static const Duration maxRetryDelay = Duration(seconds: 30);
}
