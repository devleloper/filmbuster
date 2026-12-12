import 'dart:async';

import '../../../../domain/models/app_mode.dart';
import '../../../../domain/repositories/app_preferences.dart';
import '../../../theme/app_durations.dart';

typedef ProgressSnapshot = ({Duration position, Duration duration});

/// Periodically saves watch progress for Continue watching and clears it once
/// the viewer passes 95% of the runtime.
class WatchPositionSaver {
  WatchPositionSaver({
    required AppPreferences? preferences,
    required AppMode mode,
    required int? movieId,
    required Duration interval,
    required ProgressSnapshot Function() readProgress,
  }) : _preferences = preferences,
       _mode = mode,
       _movieId = movieId,
       _interval = interval,
       _readProgress = readProgress;

  static const double _completedThreshold = 0.95;

  final AppPreferences? _preferences;
  final AppMode _mode;
  final int? _movieId;
  final Duration _interval;
  final ProgressSnapshot Function() _readProgress;

  Timer? _timer;

  void start() {
    if (_movieId == null || _preferences == null || _timer != null) return;
    _timer = Timer.periodic(_interval, (_) => unawaited(save()));
  }

  Future<void> save() async {
    final movieId = _movieId;
    final preferences = _preferences;
    if (movieId == null || preferences == null) return;
    final (:position, :duration) = _readProgress();
    try {
      if (duration > Duration.zero &&
          position.inMilliseconds / duration.inMilliseconds >
              _completedThreshold) {
        await preferences.clearPlaybackPosition(_mode, movieId);
      } else if (position >= AppDurations.resumeThreshold) {
        await preferences.setPlaybackPosition(_mode, movieId, position);
      }
    } catch (_) {
      // Ignore storage errors during background saves.
    }
  }

  Future<void> stopAndFlush() async {
    _timer?.cancel();
    _timer = null;
    await save();
  }
}
