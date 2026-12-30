abstract final class AppDurations {
  /// Longest transition under reduced motion.
  static const Duration instant = Duration(milliseconds: 100);

  static const Duration press = Duration(milliseconds: 120);
  static const Duration release = Duration(milliseconds: 140);
  static const Duration hover = Duration(milliseconds: 180);

  /// Artwork changing in the showcase and a film opening.
  static const Duration artwork = Duration(milliseconds: 360);

  static const Duration dialogEnter = Duration(milliseconds: 200);
  static const Duration sheetEnter = Duration(milliseconds: 280);
  static const Duration sheetExit = Duration(milliseconds: 220);

  static const Duration playerPanel = Duration(milliseconds: 150);

  /// Idle time after which the player hides its controls.
  static const Duration playerIdle = Duration(milliseconds: 2850);

  static const Duration fast = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);

  /// How long one film stays in the showcase before the next.
  static const Duration showcaseInterval = Duration(seconds: 8);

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

  /// Debounce window before live search queries hit the backend.
  static const Duration searchDebounce = Duration(milliseconds: 180);

  /// Delay before reporting a single tap when controls are hidden so a
  /// double-tap seek never flashes the full controls overlay.
  static const Duration doubleTapDelay = Duration(milliseconds: 210);

  /// Lifetime of the classic radiating double-tap seek burst animation.
  static const Duration seekIndicator = Duration(milliseconds: 650);

  /// Dwell time on a film page before warming up its top stream source.
  static const Duration prebufferDwell = Duration(milliseconds: 150);

  /// Base exponential backoff delay before automatically retrying a failed
  /// network poster or backdrop load.
  static const Duration imageRetryBase = Duration(milliseconds: 250);

  /// One revolution of the Telegram-style movie loading ring.
  static const Duration loaderRing = Duration(milliseconds: 1450);

  /// Full dip-to-black curtain transition duration when playback begins.
  static const Duration curtainFade = Duration(milliseconds: 1020);

  /// Rotation interval between spoiler-free movie facts while loading.
  static const Duration factInterval = Duration(seconds: 6);

  /// Cross-fade duration when rotating between movie facts.
  static const Duration factFade = Duration(milliseconds: 650);

  /// Travelling light sheen cycle across the smooth loading progress bar.
  static const Duration loaderSheen = Duration(milliseconds: 1800);

  /// Glide window when the loading progress bar advances to a new stage.
  static const Duration loaderProgressGlide = Duration(milliseconds: 420);

  /// Suppresses synthetic browser mouse hover events emitted right after a tap
  /// hides player controls so the overlay never flashes back on.
  static const Duration hoverSuppressAfterTap = Duration(milliseconds: 450);

  /// Delay before unlocking preferred orientations after a manual fullscreen
  /// exit in landscape so physical rotations work again cleanly.
  static const Duration orientationUnlockDelay = Duration(milliseconds: 600);
}
