import 'dart:async';

typedef PlaybackSessionDeleter = Future<void> Function(String sessionId);

/// Tracks active server-side playback sessions so runtime mode switches can
/// release them cleanly before tearing down the mode-scoped HTTP client.
class ActivePlaybackRegistry {
  static const Duration defaultReleaseTimeout = Duration(seconds: 2);

  final Map<String, PlaybackSessionDeleter> _active = {};

  bool get hasActiveSessions => _active.isNotEmpty;

  /// Registers [sessionId] with its [deleteSession] cleanup callback.
  void register(String sessionId, PlaybackSessionDeleter deleteSession) {
    if (sessionId.isEmpty) return;
    _active[sessionId] = deleteSession;
  }

  /// Removes [sessionId] without invoking its deleter.
  void unregister(String sessionId) {
    _active.remove(sessionId);
  }

  /// Removes [sessionId] and invokes its deleter if it was still registered.
  ///
  /// Returns `true` if a registered deleter was invoked, preventing duplicate
  /// DELETE calls when both mode-switch cleanup and bloc disposal fire.
  Future<bool> release(
    String sessionId, {
    Duration timeout = defaultReleaseTimeout,
  }) async {
    final deleter = _active.remove(sessionId);
    if (deleter == null) return false;
    try {
      await deleter(sessionId).timeout(timeout);
    } catch (_) {
      // Best-effort cleanup; never block teardown on network or timeout errors.
    }
    return true;
  }

  /// Best-effort release of all active sessions, bounded by [timeout].
  Future<void> releaseAll({Duration timeout = defaultReleaseTimeout}) async {
    if (_active.isEmpty) return;
    final entries = Map<String, PlaybackSessionDeleter>.of(_active);
    _active.clear();
    await Future.wait([
      for (final MapEntry(:key, :value) in entries.entries)
        value(key).timeout(timeout).catchError((Object _) {}),
    ]);
  }
}
