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
  String get selfHostAppsLink => 'Get the Android and macOS apps';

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
}
