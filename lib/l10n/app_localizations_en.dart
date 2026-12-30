// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Filmbuster';

  @override
  String get modeDemo => 'Demo';

  @override
  String get modeCinema => 'Cinema';

  @override
  String get modeDemoSwitching => 'Demo, switching';

  @override
  String get modeCinemaSwitching => 'Cinema, switching';

  @override
  String get modeCinemaNotConnected => 'Cinema, server not connected';

  @override
  String get modeDemoSelectedHint => 'Open movies that work offline';

  @override
  String get modeDemoSwitchHint =>
      'Switches to the offline demo and returns to Home';

  @override
  String get modeCinemaSwitchHint =>
      'Connects to your own server. Returns to Home';

  @override
  String get modeCinemaNotConnectedHint => 'Opens server settings';

  @override
  String modeCinemaConnectedHint(String host) {
    return 'Connected to $host';
  }

  @override
  String get modeCinemaConnectedNoHostHint => 'Connected to your server';

  @override
  String get tabHome => 'Home';

  @override
  String get tabSearch => 'Search';

  @override
  String get navAbout => 'About';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionTryAgain => 'Try again';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionBack => 'Back';

  @override
  String get actionClose => 'Close';

  @override
  String get actionGotIt => 'Got it';

  @override
  String get actionPlay => 'Play';

  @override
  String get actionRemove => 'Remove';

  @override
  String get bannerReconnecting => 'Reconnecting to your server…';

  @override
  String get bannerOffline =>
      'You\'re offline. Showing what was loaded before.';

  @override
  String get bannerServerSettings => 'Server settings';

  @override
  String get bannerBackOnline => 'Back online';

  @override
  String get consentTitle => 'Before you enter Cinema';

  @override
  String get consentWhatTitle => 'What Cinema does';

  @override
  String get consentWhatBody =>
      'Cinema connects Filmbuster to a server that you run yourself. Film details and Watch Providers come from TMDB through your server. Films play from the sources your server offers: open movies, public-domain films, and your personal media library.';

  @override
  String get consentYouDecideTitle => 'You decide what to play';

  @override
  String get consentYouDecideBody =>
      'Access and play only content from your server and personal media library that you have the right to view. Streaming material you have no right to access may be illegal where you live.';

  @override
  String get consentNoContentTitle => 'Filmbuster provides no content';

  @override
  String get consentNoContentBody =>
      'The app does not search for copies of films or third-party streams, and does not host media. It plays only what your server offers.';

  @override
  String get consentServerSeesTitle => 'What your server can see';

  @override
  String get consentServerSeesBody =>
      'Your server sees what you browse and play, along with this device\'s network address. TMDB receives your server\'s requests for film details and Watch Providers. Posters and photos load straight from TMDB\'s image servers, so TMDB also sees this device\'s network address. Open movies stream straight from the Blender Foundation\'s video server, which sees this device\'s network address. The app sends nothing to its developer.';

  @override
  String get consentGoingBackTitle => 'Going back';

  @override
  String get consentGoingBackBody =>
      'You can return to Demo at any time with the Demo / Cinema switch next to the logo. Your Demo progress stays where you left it.';

  @override
  String get consentStayInDemo => 'Stay in Demo';

  @override
  String get consentContinue => 'I understand, continue';

  @override
  String get selfHostTitle => 'Cinema runs on your own server';

  @override
  String get selfHostStep1 =>
      '1. Run the Filmbuster server on a computer at home.';

  @override
  String get selfHostStep2 =>
      '2. Open the Filmbuster page that your server serves.';

  @override
  String get selfHostStep3 => '3. Choose Cinema there.';

  @override
  String get selfHostGuideLink => 'Read the self-hosting guide';

  @override
  String get selfHostAppsLink => 'Build the Android and macOS apps';

  @override
  String get connectTitle => 'Connect your server';

  @override
  String get connectSameOriginBody =>
      'Connecting to the Filmbuster server hosting this page.';

  @override
  String get connectEnterAddressBody =>
      'Enter the address of your Filmbuster server. It must be reachable from this device.';

  @override
  String get connectServerAddressLabel => 'Server address';

  @override
  String get connectServerAddressHint => 'https://media.home.arpa';

  @override
  String get connectServerAddressHelper =>
      'Use https. Plain http works only for addresses on your home network.';

  @override
  String get serverAddressEmpty => 'Enter your server\'s address.';

  @override
  String get serverAddressMalformed =>
      'This doesn\'t look like a web address. Example: https://media.home.arpa';

  @override
  String get serverAddressPublicHttp =>
      'Use https for servers outside your home network.';

  @override
  String get serverAddressQuery => 'Remove everything after ? or #.';

  @override
  String get serverFeatureOpenMovies => 'Open movies';

  @override
  String get serverFeaturePublicDomain => 'Public domain';

  @override
  String get serverFeatureLibrary => 'Library';

  @override
  String get serverFeatureCatalogue => 'TMDB catalogue';

  @override
  String get connectAction => 'Connect';

  @override
  String get connectBackToDemo => 'Back to Demo';

  @override
  String get connectGuideLink => 'How to set up a server';

  @override
  String get connectStepReaching => 'Reaching the server';

  @override
  String get connectStepCapabilities => 'Reading what it can do';

  @override
  String connectAnnounceConnected(String host) {
    return 'Connected to $host';
  }

  @override
  String get probeUnreachableTitle => 'Can\'t reach the server';

  @override
  String get probeUnreachableBody =>
      'Check the address and that the server is running. On a phone, make sure you\'re on the same network or VPN as the server.';

  @override
  String get probeTlsTitle => 'The server\'s certificate isn\'t trusted';

  @override
  String get probeTlsBody =>
      'The connection was stopped to keep it private. Install a valid certificate on the server, or trust it on this device.';

  @override
  String get probeLocalNetworkTitle =>
      'Filmbuster can\'t use your local network';

  @override
  String get probeLocalNetworkBody =>
      'Allow Local Network for Filmbuster in Settings › Privacy & Security, then try again.';

  @override
  String get probePlainHttpTitle => 'This device blocks plain http';

  @override
  String get probePlainHttpBody => 'Use https for this server.';

  @override
  String get probeWrongServiceTitle => 'This isn\'t a Filmbuster server';

  @override
  String get probeWrongServiceBody =>
      'Something answered at this address, but it isn\'t Filmbuster. Check the port and path.';

  @override
  String get probeVersionTooOldTitle => 'Your server needs an update';

  @override
  String probeVersionTooOldBody(String version) {
    return 'This app needs server version 1.2 or newer. Your server reports $version.';
  }

  @override
  String get probeOlderVersionFallback => 'an older version';

  @override
  String get probeRefusedDeviceTitle => 'The server refused this device';

  @override
  String get probeRefusedDeviceBody =>
      'The server accepts only devices on its own network. Connect through your home network or VPN.';

  @override
  String get probeOfflineTitle => 'You\'re offline';

  @override
  String get probeOfflineBody =>
      'Connect this device to a network, then try again.';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutServerTitle => 'Server';

  @override
  String get aboutServerNoAddress => 'No server address configured.';

  @override
  String get aboutServerConnected => 'Connected';

  @override
  String aboutServerConnectedWithFeatures(String features) {
    return 'Connected · $features';
  }

  @override
  String get aboutServerNotConnected => 'Not connected';

  @override
  String get aboutServerChange => 'Change server';

  @override
  String get aboutServerSwitchToDemo => 'Switch to Demo';

  @override
  String get homeContinueWatching => 'Continue watching';

  @override
  String detailResumeFrom(String time) {
    return 'Resume from $time';
  }

  @override
  String detailResumeSemantic(String title, String time) {
    return 'Resume $title from $time';
  }

  @override
  String get detailStartOver => 'Start over';

  @override
  String detailStartOverSemantic(String title) {
    return 'Start $title over';
  }

  @override
  String get detailOtherSources => 'Other sources';

  @override
  String get detailChooseSourceTitle => 'Choose a source';

  @override
  String get detailConvertedForDevice => 'Converted for this device';

  @override
  String get detailWhereToWatchTitle => 'Where to watch';

  @override
  String detailRegionButton(String region) {
    return 'Region: $region';
  }

  @override
  String get detailChooseRegionTitle => 'Choose region';

  @override
  String get detailFilterRegionsHint => 'Filter regions';

  @override
  String get detailProviderStream => 'Stream';

  @override
  String get detailProviderFree => 'Free';

  @override
  String get detailProviderAds => 'With ads';

  @override
  String get detailProviderRent => 'Rent';

  @override
  String get detailProviderBuy => 'Buy';

  @override
  String get detailSeeAllOnTmdb => 'See all options on TMDB';

  @override
  String get detailJustWatchAttribution => 'Availability data by JustWatch';

  @override
  String detailNotAvailableInRegion(String region) {
    return 'Not available to stream in $region.';
  }

  @override
  String get detailChangeRegion => 'Change region';

  @override
  String get detailWatchProvidersError => 'Couldn\'t load where to watch.';

  @override
  String get detailWatchTrailer => 'Watch trailer';

  @override
  String get playerQualityTitle => 'Quality';

  @override
  String get playerQualityAuto => 'Auto';

  @override
  String get playerQuality1080p => '1080p (8 Mbps)';

  @override
  String get playerQuality720p => '720p (4 Mbps)';

  @override
  String get playerQuality480p => '480p (1.5 Mbps)';

  @override
  String get playerAudioTitle => 'Audio';

  @override
  String get playerSubtitlesTitle => 'Subtitles';

  @override
  String get playerSubtitlesOff => 'Off';

  @override
  String get playerVrLabel => 'VR';

  @override
  String get playerPipLabel => 'Picture in picture';

  @override
  String get playerFullscreenLabel => 'Fullscreen';

  @override
  String get playerExitFullscreenLabel => 'Exit fullscreen';

  @override
  String get playerWaitingFileReady => 'Getting the file ready…';

  @override
  String get playerWaitingNetwork => 'Waiting for the network…';

  @override
  String get playerReconnecting => 'Reconnecting…';

  @override
  String get playerErrorTitle => 'Playback error';

  @override
  String get modeGroupLabel => 'App mode';

  @override
  String get commonLoading => 'Loading';

  @override
  String get commonNoPoster => 'No poster';

  @override
  String get commonGoBack => 'Go back';

  @override
  String metaMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get carouselPosition => 'Featured film';

  @override
  String carouselSlide(int index, int count) {
    return '$index of $count';
  }

  @override
  String get carouselPause => 'Pause featured films';

  @override
  String get carouselResume => 'Play featured films';

  @override
  String get carouselPrevious => 'Previous film';

  @override
  String get carouselNext => 'Next film';

  @override
  String carouselOpenFilm(String title) {
    return 'Open $title';
  }

  @override
  String carouselShowFilm(String title) {
    return 'Show $title';
  }

  @override
  String get homeFilmDetails => 'Details';

  @override
  String get homeNext => 'Next';

  @override
  String fileSizeMegabytes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString MB';
  }

  @override
  String fileSizeGigabytes(double count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String countString = countNumberFormat.format(count);

    return '$countString GB';
  }

  @override
  String get homeRefresh => 'Refresh catalogue';

  @override
  String get homeOpenMovies => 'Open movies';

  @override
  String get homePopular => 'Popular';

  @override
  String get homeTopRated => 'Top rated';

  @override
  String get homeTrending => 'Trending today';

  @override
  String get homeEmptyTitle => 'Nothing to show yet';

  @override
  String get homeEmptyBody =>
      'The catalogue came back empty. Try again in a moment.';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchHint => 'Film title';

  @override
  String get searchSubmit => 'Find';

  @override
  String get searchClear => 'Clear';

  @override
  String get searchReset => 'Clear search';

  @override
  String get searchUnavailable => 'Search is unavailable';

  @override
  String get searchEmptyBody => 'Enter a film title';

  @override
  String get searchNoResultsTitle => 'Nothing found';

  @override
  String get searchNoResultsBody => 'Check the title or enter another one.';

  @override
  String searchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count films found',
      one: '$count film found',
    );
    return '$_temp0';
  }

  @override
  String get searchNeedsServerTitle => 'Connect your server to search';

  @override
  String get searchNeedsServerBody =>
      'Go to Home to enter the address of your Filmbuster server.';

  @override
  String get detailNoOverview => 'No description.';

  @override
  String get detailCrewTitle => 'Film crew';

  @override
  String get detailCastAndCrewTitle => 'Cast and crew';

  @override
  String get detailSimilarTitle => 'You might like';

  @override
  String get detailSourcesUnavailable => 'Sources are unavailable.';

  @override
  String get detailNoSources => 'There is nothing to play for this film yet.';

  @override
  String get detailRetrySources => 'Retry loading sources';

  @override
  String detailLicenseLink(String name) {
    return 'License: $name';
  }

  @override
  String detailSourceLink(String name) {
    return 'Source: $name';
  }

  @override
  String get attributionModified => 'Poster and still cropped and resized.';

  @override
  String get personFilmography => 'Filmography';

  @override
  String get personNoFilms => 'No films listed.';

  @override
  String get playerPlay => 'Play';

  @override
  String get playerPause => 'Pause';

  @override
  String get playerSeek => 'Seek';

  @override
  String playerSkipBack(int seconds) {
    return 'Back $seconds seconds';
  }

  @override
  String playerSkipForward(int seconds) {
    return 'Forward $seconds seconds';
  }

  @override
  String playerElapsed(String position, String duration) {
    return '$position of $duration';
  }

  @override
  String get playerShowControls => 'Show player controls';

  @override
  String playerQualityButton(String quality) {
    return 'Quality: $quality';
  }

  @override
  String playerTrackNumber(int number) {
    return 'Track $number';
  }

  @override
  String playerTrackLanguage(String language) {
    return 'Language: $language';
  }

  @override
  String get playerLoading => 'Loading the film';

  @override
  String get playerBuffering => 'Buffering…';

  @override
  String get playerErrorNoSource =>
      'No playable source was provided for this film.';

  @override
  String get playerErrorNoUrl =>
      'The server returned no playable address for this source.';

  @override
  String get playerErrorNeverStarted =>
      'This source never started playing. Try another one.';

  @override
  String get playerErrorSourceStalled =>
      'This source stopped responding. Try another one.';

  @override
  String get playerErrorStalled =>
      'The player stopped responding. Reconnecting.';

  @override
  String playerErrorQualitySwitch(String quality) {
    return 'Couldn’t switch. Playing $quality';
  }

  @override
  String get playerErrorLoad => 'Couldn’t load the film';

  @override
  String get vrChooseEnvironment => 'Choose your environment';

  @override
  String get vrBlackScreen => 'Black screen';

  @override
  String get vrSpatial => 'Spatial';

  @override
  String get vrEnter => 'Enter VR';

  @override
  String get vrDimming => 'Background dimming';

  @override
  String get vrBright => 'Bright';

  @override
  String get vrDark => 'Dark';

  @override
  String get vrRecenter => 'Recenter';

  @override
  String vrDimmingLevel(int percent) {
    return 'Dimming: $percent%';
  }

  @override
  String get vrHoldToExit => 'Hold to exit…';

  @override
  String get vrCameraPermission =>
      'Camera permission required. Tap to open settings.';

  @override
  String get aboutDataSourceTitle => 'Data source';

  @override
  String get aboutTmdbLink => 'The Movie Database website';

  @override
  String get aboutOpenMoviesTitle => 'Open movies';

  @override
  String get aboutOpenMoviesBody =>
      'Blender Foundation films play from their public releases. Posters and stills are cropped and resized.';

  @override
  String aboutDirectedBy(String name) {
    return 'Directed by $name';
  }

  @override
  String get aboutSourceLink => 'Source';

  @override
  String aboutLicenseLink(String name) {
    return 'License $name';
  }

  @override
  String get aboutLicensesTitle => 'Licenses';

  @override
  String get aboutOpenSourceLicenses => 'Open-source licenses';

  @override
  String aboutVersion(String version, String build) {
    return 'Version $version ($build)';
  }

  @override
  String get aboutDiagnosticsTitle => 'Diagnostics';

  @override
  String get aboutDiagnosticsBody =>
      'The app keeps its recent log on this device only. Copy it to attach to a bug report.';

  @override
  String get aboutCopyLog => 'Copy app log';

  @override
  String get aboutLogCopied => 'App log copied';

  @override
  String get aboutLogEmpty => 'The app log is empty';

  @override
  String get aboutLogCopyFailed => 'Couldn\'t copy the app log';

  @override
  String get failureNetwork =>
      'Cannot connect to the server. Check your connection.';

  @override
  String get failureTimeout => 'The server took too long to answer. Try again.';

  @override
  String get failureServer => 'Server error. Try again later.';

  @override
  String get failureForbidden => 'The server denied access.';

  @override
  String get failureNotFound => 'Nothing was found here.';

  @override
  String get failureMovieNotFound => 'Film not found.';

  @override
  String get failurePersonNotFound => 'Person not found.';

  @override
  String get failureValidation => 'Invalid request. Check what you entered.';

  @override
  String get failureParsing => 'Unexpected answer from the server.';

  @override
  String get failureUnknown => 'Something went wrong. Try again.';

  @override
  String get genreAction => 'Action';

  @override
  String get genreAdventure => 'Adventure';

  @override
  String get genreAnimation => 'Animation';

  @override
  String get genreComedy => 'Comedy';

  @override
  String get genreCrime => 'Crime';

  @override
  String get genreDocumentary => 'Documentary';

  @override
  String get genreDrama => 'Drama';

  @override
  String get genreFamily => 'Family';

  @override
  String get genreFantasy => 'Fantasy';

  @override
  String get genreHistory => 'History';

  @override
  String get genreHorror => 'Horror';

  @override
  String get genreMusic => 'Music';

  @override
  String get genreMystery => 'Mystery';

  @override
  String get genreRomance => 'Romance';

  @override
  String get genreScienceFiction => 'Science Fiction';

  @override
  String get genreTvMovie => 'TV Movie';

  @override
  String get genreThriller => 'Thriller';

  @override
  String get genreWar => 'War';

  @override
  String get genreWestern => 'Western';

  @override
  String get genreShort => 'Short';

  @override
  String get jobDirector => 'Director';

  @override
  String get jobScreenplay => 'Screenplay';

  @override
  String get jobWriter => 'Writer';

  @override
  String get jobProducer => 'Producer';

  @override
  String get jobExecutiveProducer => 'Executive Producer';

  @override
  String get jobOriginalMusicComposer => 'Original Music Composer';

  @override
  String get jobDirectorofPhotography => 'Director of Photography';

  @override
  String get jobEditor => 'Editor';

  @override
  String get jobNovel => 'Novel';

  @override
  String get jobStory => 'Story';

  @override
  String get jobCharacters => 'Characters';

  @override
  String get departmentActing => 'Actor';

  @override
  String get departmentDirecting => 'Director';

  @override
  String get departmentWriting => 'Writer';

  @override
  String get departmentProduction => 'Producer';

  @override
  String get departmentSound => 'Sound';

  @override
  String get departmentCamera => 'Camera';

  @override
  String get departmentEditing => 'Editor';

  @override
  String playerSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get vrTitle => 'VR cinema';

  @override
  String get vrGestureHint =>
      'Tilt to seek · Double-tap to recenter · Hold to exit';

  @override
  String get vrBlackScreenHint => 'Pure dark theater for maximum contrast';

  @override
  String get vrSpatialHint => 'Live camera passthrough around the screen';

  @override
  String get searchRecentTitle => 'Recent searches';

  @override
  String get searchClearHistory => 'Clear';

  @override
  String searchCorrectedNotice(String query) {
    return 'Showing results for “$query”';
  }

  @override
  String get searchVoiceLabel => 'Voice search';

  @override
  String get searchKeyboardLabel => 'On-screen keyboard';

  @override
  String get keyboardSpace => 'Space';

  @override
  String get keyboardClear => 'Clear';

  @override
  String get keyboardBackspace => 'Backspace';

  @override
  String get voiceSearchTitle => 'Voice search';

  @override
  String get voiceSearchHint => 'Say a movie title…';

  @override
  String get voiceSearchListening => 'Listening…';

  @override
  String get voiceSearchRequestingPermission => 'Requesting microphone access…';

  @override
  String get voiceSearchProcessing => 'Recognizing…';

  @override
  String get voiceSearchNoSpeech => 'No speech detected. Try again.';

  @override
  String get voiceSearchPermissionDenied =>
      'Microphone permission is required for voice search.';

  @override
  String get voiceSearchUnavailable =>
      'Voice search is unavailable on this device. Use text search instead.';

  @override
  String get voiceSearchError => 'Voice recognition failed. Try again.';

  @override
  String get voiceSearchStop => 'Stop';

  @override
  String get voiceSearchApply => 'Search';

  @override
  String get voiceSearchPrivacyNote =>
      'Audio is processed by your device or browser speech service and is not stored.';

  @override
  String get tabFavorites => 'Favorites';

  @override
  String get tabHistory => 'History';

  @override
  String get tabSettings => 'Settings';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoritesAdd => 'Add to favorites';

  @override
  String get favoritesRemove => 'Remove from favorites';

  @override
  String get favoritesEmptyTitle => 'No favorites yet';

  @override
  String get favoritesEmptyBody =>
      'Tap the heart on any film page to keep it here.';

  @override
  String get historyTitle => 'Watch history';

  @override
  String get historyClear => 'Clear history';

  @override
  String get historyEmptyTitle => 'No watch history';

  @override
  String get historyEmptyBody =>
      'Films you watch will appear here so you can pick up where you left off.';

  @override
  String get historyRemove => 'Remove from history';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get settingsLanguageDescription => 'Choose the interface language.';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageRu => 'Русский';

  @override
  String get settingsPlaybackTitle => 'Playback';

  @override
  String get settingsAutoplayShowcase => 'Autoplay featured showcase';

  @override
  String get settingsReducedMotion => 'Reduce animations';

  @override
  String get settingsServerTitle => 'Cinema server';

  @override
  String get playerStageConnecting => 'Connecting to server…';

  @override
  String get playerStagePreparing => 'Preparing video stream…';

  @override
  String get playerStageBuffering => 'Buffering first frames…';

  @override
  String get playerStageReady => 'Starting playback…';

  @override
  String get playerFactEyebrow => 'Did you know?';

  @override
  String get playerFactSourceKinopoisk => 'Kinopoisk';

  @override
  String get playerFactSourceImdb => 'IMDb';

  @override
  String get playerFactSourceWikipedia => 'Film facts';

  @override
  String get playerFactSourceTmdb => 'About the film';

  @override
  String get playerAirPlayLabel => 'AirPlay';

  @override
  String get playerAmbientBlurOn => 'Ambient glow on';

  @override
  String get playerAmbientBlurOff => 'Ambient glow off';
}
