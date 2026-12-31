import 'package:equatable/equatable.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../domain/models/movie_fact.dart';
import '../../../../domain/models/player_source.dart';
import '../models/playback_status.dart';
import '../models/player_notice.dart';
import '../models/player_tracks.dart';

class PlayerState extends Equatable {
  const PlayerState({
    this.loading = true,
    this.loadingStage = PlayerLoadingStage.initial,
    this.loadingProgress = 0.12,
    this.loadingAnimationAsset = 'assets/animations/cat.json',
    this.movieFacts = const [],
    this.failure,
    this.playback,
    this.tracks = PlayerTracks.empty,
    this.currentSource,
    this.isSwitchingQuality = false,
    this.isSeekBuffering = false,
    this.pendingSeekTarget,
    this.engineGeneration = 0,
    this.fillsScreen = false,
    this.ambientBlurEnabled = true,
    this.isFullscreen = false,
    this.movieTitle,
    this.sources = const [],
    this.notice,
    this.noticeId = 0,
    this.waiting,
    this.maxBitrate,
    this.supportsBitrateCap = false,
    this.isMuted = false,
    this.volume = 100,
  });

  final bool loading;
  final PlayerLoadingStage loadingStage;

  /// Normalized `0.0..1.0` stage progress while [loading] is true.
  final double loadingProgress;

  /// Bundled Telegram animated sticker asset shown while loading.
  final String loadingAnimationAsset;

  /// Spoiler-free trivia and production facts displayed while loading.
  final List<MovieFact> movieFacts;

  final AppFailure? failure;
  final PlaybackStatus? playback;
  final PlayerTracks tracks;
  final PlayerSource? currentSource;
  final bool isSwitchingQuality;

  /// A seek or a stream rebuild is in progress.
  final bool isSeekBuffering;

  /// Where the viewer asked to seek, until playback gets there.
  final Duration? pendingSeekTarget;

  /// Changes whenever the engine replaces its player, and with it the
  /// render handle.
  final int engineGeneration;

  /// The video is zoomed until it covers the window.
  final bool fillsScreen;

  /// Whether portrait mode renders the blurred ambient backdrop around video.
  final bool ambientBlurEnabled;
  final bool isFullscreen;

  final String? movieTitle;
  final List<PlayerSource> sources;

  final PlayerNotice? notice;

  /// Grows with every notice set through [copyWith], so a repeated one
  /// shows again.
  final int noticeId;

  /// Set while the network or the server holds playback up.
  final PlayerWait? waiting;

  /// Active server-side bitrate cap in bits/sec, or `null` for Auto.
  final int? maxBitrate;

  /// Whether the server supports transcode bitrate caps for this stream.
  final bool supportsBitrateCap;

  final bool isMuted;
  final double volume;

  bool get hasVideo => playback != null;

  /// The video stands still although the viewer wants it to play.
  bool get isBuffering =>
      isSeekBuffering ||
      isSwitchingQuality ||
      waiting != null ||
      (playback != null && playback!.playing && playback!.buffering);

  /// Ignores playback progress, which only moves the controls.
  bool sameSurfaceAs(PlayerState other) =>
      loading == other.loading &&
      loadingStage == other.loadingStage &&
      loadingProgress == other.loadingProgress &&
      loadingAnimationAsset == other.loadingAnimationAsset &&
      movieFacts == other.movieFacts &&
      failure == other.failure &&
      (currentSource != null) == (other.currentSource != null) &&
      hasVideo == other.hasVideo &&
      engineGeneration == other.engineGeneration &&
      fillsScreen == other.fillsScreen &&
      ambientBlurEnabled == other.ambientBlurEnabled &&
      isBuffering == other.isBuffering &&
      waiting == other.waiting &&
      playback?.aspectRatio == other.playback?.aspectRatio;

  @override
  List<Object?> get props => [
    loading,
    loadingStage,
    loadingProgress,
    loadingAnimationAsset,
    movieFacts,
    failure,
    playback,
    tracks,
    currentSource,
    isSwitchingQuality,
    isSeekBuffering,
    pendingSeekTarget,
    engineGeneration,
    fillsScreen,
    ambientBlurEnabled,
    isFullscreen,
    movieTitle,
    sources,
    notice,
    noticeId,
    waiting,
    maxBitrate,
    supportsBitrateCap,
    isMuted,
    volume,
  ];

  PlayerState copyWith({
    bool? loading,
    PlayerLoadingStage? loadingStage,
    double? loadingProgress,
    String? loadingAnimationAsset,
    List<MovieFact>? movieFacts,
    AppFailure? failure,
    bool clearFailure = false,
    PlaybackStatus? playback,
    PlayerTracks? tracks,
    PlayerSource? currentSource,
    bool? isSwitchingQuality,
    bool? isSeekBuffering,
    Duration? pendingSeekTarget,
    bool clearPendingSeekTarget = false,
    int? engineGeneration,
    bool? fillsScreen,
    bool? ambientBlurEnabled,
    bool? isFullscreen,
    PlayerNotice? notice,
    PlayerWait? waiting,
    bool clearWaiting = false,
    int? maxBitrate,
    bool clearMaxBitrate = false,
    bool? supportsBitrateCap,
    bool? isMuted,
    double? volume,
  }) {
    return PlayerState(
      loading: loading ?? this.loading,
      loadingStage: loadingStage ?? this.loadingStage,
      loadingProgress: loadingProgress ?? this.loadingProgress,
      loadingAnimationAsset:
          loadingAnimationAsset ?? this.loadingAnimationAsset,
      movieFacts: movieFacts ?? this.movieFacts,
      failure: clearFailure ? null : (failure ?? this.failure),
      playback: playback ?? this.playback,
      tracks: tracks ?? this.tracks,
      currentSource: currentSource ?? this.currentSource,
      isSwitchingQuality: isSwitchingQuality ?? this.isSwitchingQuality,
      isSeekBuffering: isSeekBuffering ?? this.isSeekBuffering,
      pendingSeekTarget: clearPendingSeekTarget
          ? null
          : (pendingSeekTarget ?? this.pendingSeekTarget),
      engineGeneration: engineGeneration ?? this.engineGeneration,
      fillsScreen: fillsScreen ?? this.fillsScreen,
      ambientBlurEnabled: ambientBlurEnabled ?? this.ambientBlurEnabled,
      isFullscreen: isFullscreen ?? this.isFullscreen,
      movieTitle: movieTitle,
      sources: sources,
      notice: notice ?? this.notice,
      noticeId: notice == null ? noticeId : noticeId + 1,
      waiting: clearWaiting ? null : (waiting ?? this.waiting),
      maxBitrate: clearMaxBitrate ? null : (maxBitrate ?? this.maxBitrate),
      supportsBitrateCap: supportsBitrateCap ?? this.supportsBitrateCap,
      isMuted: isMuted ?? this.isMuted,
      volume: volume ?? this.volume,
    );
  }
}
