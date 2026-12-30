import '../../../../../domain/models/player_source.dart';
import '../../../../../domain/models/tmdb_movie.dart';
import '../../bloc/player_state.dart';
import '../../models/playback_status.dart';
import '../../models/player_tracks.dart';

/// What the player controls show.
class PlayerOverlayData {
  const PlayerOverlayData({
    required this.status,
    this.tracks = PlayerTracks.empty,
    this.sources = const [],
    this.sourceSizes = const {},
    this.currentSource,
    this.isSwitchingQuality = false,
    this.isBuffering = false,
    this.fillsScreen = false,
    this.ambientBlurEnabled = true,
    this.isFullscreen = false,
    this.fullscreenZooms = false,
    this.pendingSeekTarget,
    this.movieTitle,
    this.movie,
    this.maxBitrate,
    this.supportsBitrateCap = false,
    this.supportsPip = false,
    this.supportsVr = false,
    this.supportsAirPlay = false,
    this.showAmbientBlurToggle = false,
  });

  /// The controls for [state], which has video once loading is over.
  PlayerOverlayData.of(
    PlayerState state, {
    TmdbMovie? movie,
    Map<String, int> sourceSizes = const {},
    required bool supportsPip,
    required bool supportsVr,
    required bool fullscreenZooms,
    bool supportsAirPlay = false,
    bool showAmbientBlurToggle = false,
  }) : this(
         status: state.playback!,
         tracks: state.tracks,
         sources: state.sources,
         sourceSizes: sourceSizes,
         currentSource: state.currentSource,
         isSwitchingQuality: state.isSwitchingQuality,
         isBuffering: state.isBuffering,
         fillsScreen: state.fillsScreen,
         ambientBlurEnabled: state.ambientBlurEnabled,
         isFullscreen: state.isFullscreen,
         fullscreenZooms: fullscreenZooms,
         pendingSeekTarget: state.pendingSeekTarget,
         movieTitle: state.movieTitle,
         movie: movie,
         maxBitrate: state.maxBitrate,
         supportsBitrateCap: state.supportsBitrateCap,
         supportsPip: supportsPip,
         supportsVr: supportsVr,
         supportsAirPlay: supportsAirPlay,
         showAmbientBlurToggle: showAmbientBlurToggle,
       );

  final PlaybackStatus status;
  final PlayerTracks tracks;
  final List<PlayerSource> sources;

  /// File sizes in bytes by the URL of the source, as far as they are known.
  final Map<String, int> sourceSizes;
  final PlayerSource? currentSource;
  final bool isSwitchingQuality;
  final bool isBuffering;

  /// The video is zoomed until it covers the window.
  final bool fillsScreen;
  final bool ambientBlurEnabled;
  final bool isFullscreen;

  /// The window has no more room to take, so the fullscreen control zooms the
  /// video instead.
  final bool fullscreenZooms;

  /// Where the viewer asked to seek, until playback gets there.
  final Duration? pendingSeekTarget;

  final String? movieTitle;
  final TmdbMovie? movie;
  final int? maxBitrate;
  final bool supportsBitrateCap;
  final bool supportsPip;
  final bool supportsVr;
  final bool supportsAirPlay;
  final bool showAmbientBlurToggle;

  /// The fullscreen control offers the way back.
  bool get isEnlarged => isFullscreen || fillsScreen;

  /// The fullscreen control changes the zoom and not fullscreen.
  bool get fullscreenControlZooms =>
      !isFullscreen && (fillsScreen || fullscreenZooms);

  bool get hasQualityChoice => sources.isNotEmpty || supportsBitrateCap;
}
