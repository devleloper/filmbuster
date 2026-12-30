import 'package:equatable/equatable.dart';

import '../models/movie_fact.dart';
import '../models/playback_session.dart';
import '../models/server_capabilities.dart';
import '../models/watch_providers.dart';

/// Diagnostic categories for a failed server probe.
enum ServerProbeErrorKind {
  unreachable,
  tlsUntrusted,
  localNetworkDenied,
  plainHttpBlocked,
  wrongService,
  versionTooOld,
  refusedDevice,
  offline,
  cancelled,
}

/// Progress steps executed while probing a Filmbuster server.
enum ServerProbeStep { health, capabilities }

/// Cooperative cancellation token passed to [ServerProber.probe].
class ProbeCancellation {
  bool _cancelled = false;
  final List<void Function()> _listeners = [];

  bool get isCancelled => _cancelled;

  void addListener(void Function() listener) {
    if (_cancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final listener in List<void Function()>.of(_listeners)) {
      listener();
    }
    _listeners.clear();
  }
}

/// Outcome of probing a Filmbuster server (`/healthz` and `/capabilities`).
sealed class ServerProbeResult extends Equatable {
  const ServerProbeResult();
}

final class ServerProbeSuccess extends ServerProbeResult {
  const ServerProbeSuccess({
    required this.normalizedUri,
    required this.serverVersion,
    required this.capabilities,
  });

  final Uri normalizedUri;
  final String serverVersion;
  final ServerCapabilities capabilities;

  @override
  List<Object?> get props => [normalizedUri, serverVersion, capabilities];
}

final class ServerProbeFailure extends ServerProbeResult {
  const ServerProbeFailure({required this.kind, this.reportedVersion});

  final ServerProbeErrorKind kind;
  final String? reportedVersion;

  @override
  List<Object?> get props => [kind, reportedVersion];
}

/// Probes any candidate Filmbuster server URL without mutating the active DI
/// scope.
abstract interface class ServerProber {
  Future<ServerProbeResult> probe(
    Uri baseUrl, {
    void Function(ServerProbeStep step, bool done)? onStep,
    ProbeCancellation? cancellation,
  });
}

/// Cinema-mode API operations (capabilities, watch providers, and playback
/// sessions).
abstract interface class CinemaRepository {
  Future<ServerProbeResult> probeServer(
    Uri baseUrl, {
    void Function(ServerProbeStep step, bool done)? onStep,
    ProbeCancellation? cancellation,
  });

  Future<ServerCapabilities> getCapabilities();

  Future<WatchProviderResult> getWatchProviders(
    int tmdbId, {
    String region = 'US',
  });

  Future<PlaybackSession> createPlaybackSession({
    required String sourceId,
    required PlaybackProfile profile,
    double? startAt,
    int? maxBitrate,
    String? audioTrackId,
    String? burnInSubtitleId,
  });

  Future<void> deletePlaybackSession(String sessionId);
}

/// Optional best-effort warm-up hook that asks the server to pre-buffer a
/// candidate stream source before the user presses Play.
abstract interface class PlaybackPreparer {
  Future<void> preparePlayback(String sourceId, {PlaybackProfile? profile});
}

/// Optional atomic session-replacement hook so seeks, audio switches, and
/// bitrate changes release the previous server transcode slot before opening
/// the new session.
abstract interface class SessionReplacer {
  Future<PlaybackSession> replacePlaybackSession({
    required String sourceId,
    required PlaybackProfile profile,
    String? replaceSessionId,
    double? startAt,
    int? maxBitrate,
    String? audioTrackId,
    String? burnInSubtitleId,
  });
}

/// Optional hook for fetching spoiler-free trivia and production facts shown
/// while a movie is loading.
abstract interface class MovieFactsProvider {
  Future<List<MovieFact>> getMovieFacts(int tmdbId, {String? language});
}
