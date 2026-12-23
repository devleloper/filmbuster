import 'package:flutter/widgets.dart';

import 'app_durations.dart';

/// Honours the platform's reduce-motion setting (iOS Reduce Motion, Android
/// Remove animations).
abstract final class AppMotion {
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [duration], or [Duration.zero] when the user asked for reduced motion.
  /// For anything that moves or scales.
  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;

  /// [duration], cut to [AppDurations.instant] under reduced motion. For
  /// fades, which stay but get out of the way.
  static Duration fade(BuildContext context, Duration duration) =>
      reduced(context) && duration > AppDurations.instant
      ? AppDurations.instant
      : duration;
}
