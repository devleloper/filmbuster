import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Filmbuster'**
  String get appName;

  /// No description provided for @modeDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get modeDemo;

  /// No description provided for @modeCinema.
  ///
  /// In en, this message translates to:
  /// **'Cinema'**
  String get modeCinema;

  /// No description provided for @modeDemoSwitching.
  ///
  /// In en, this message translates to:
  /// **'Demo, switching'**
  String get modeDemoSwitching;

  /// No description provided for @modeCinemaSwitching.
  ///
  /// In en, this message translates to:
  /// **'Cinema, switching'**
  String get modeCinemaSwitching;

  /// No description provided for @modeCinemaNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Cinema, server not connected'**
  String get modeCinemaNotConnected;

  /// No description provided for @modeDemoSelectedHint.
  ///
  /// In en, this message translates to:
  /// **'Open movies that work offline'**
  String get modeDemoSelectedHint;

  /// No description provided for @modeDemoSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Switches to the offline demo and returns to Home'**
  String get modeDemoSwitchHint;

  /// No description provided for @modeCinemaSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Connects to your own server. Returns to Home'**
  String get modeCinemaSwitchHint;

  /// No description provided for @modeCinemaNotConnectedHint.
  ///
  /// In en, this message translates to:
  /// **'Opens server settings'**
  String get modeCinemaNotConnectedHint;

  /// No description provided for @modeCinemaConnectedHint.
  ///
  /// In en, this message translates to:
  /// **'Connected to {host}'**
  String modeCinemaConnectedHint(String host);

  /// No description provided for @modeCinemaConnectedNoHostHint.
  ///
  /// In en, this message translates to:
  /// **'Connected to your server'**
  String get modeCinemaConnectedNoHostHint;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get tabSearch;

  /// No description provided for @navAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get navAbout;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get actionRetry;

  /// No description provided for @actionTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionTryAgain;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get actionBack;

  /// No description provided for @actionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// No description provided for @actionGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get actionGotIt;

  /// No description provided for @actionPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get actionPlay;

  /// No description provided for @actionRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get actionRemove;

  /// No description provided for @bannerReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting to your server…'**
  String get bannerReconnecting;

  /// No description provided for @bannerOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Showing what was loaded before.'**
  String get bannerOffline;

  /// No description provided for @bannerServerSettings.
  ///
  /// In en, this message translates to:
  /// **'Server settings'**
  String get bannerServerSettings;

  /// No description provided for @bannerBackOnline.
  ///
  /// In en, this message translates to:
  /// **'Back online'**
  String get bannerBackOnline;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you enter Cinema'**
  String get consentTitle;

  /// No description provided for @consentWhatTitle.
  ///
  /// In en, this message translates to:
  /// **'What Cinema does'**
  String get consentWhatTitle;

  /// No description provided for @consentWhatBody.
  ///
  /// In en, this message translates to:
  /// **'Cinema connects Filmbuster to a server that you run yourself. Film details and Watch Providers come from TMDB through your server. Films play from the sources your server offers: open movies, public-domain films, and your personal media library.'**
  String get consentWhatBody;

  /// No description provided for @consentYouDecideTitle.
  ///
  /// In en, this message translates to:
  /// **'You decide what to play'**
  String get consentYouDecideTitle;

  /// No description provided for @consentYouDecideBody.
  ///
  /// In en, this message translates to:
  /// **'Access and play only content from your server and personal media library that you have the right to view. Streaming material you have no right to access may be illegal where you live.'**
  String get consentYouDecideBody;

  /// No description provided for @consentNoContentTitle.
  ///
  /// In en, this message translates to:
  /// **'Filmbuster provides no content'**
  String get consentNoContentTitle;

  /// No description provided for @consentNoContentBody.
  ///
  /// In en, this message translates to:
  /// **'The app does not search for copies of films or third-party streams, and does not host media. It plays only what your server offers.'**
  String get consentNoContentBody;

  /// No description provided for @consentServerSeesTitle.
  ///
  /// In en, this message translates to:
  /// **'What your server can see'**
  String get consentServerSeesTitle;

  /// No description provided for @consentServerSeesBody.
  ///
  /// In en, this message translates to:
  /// **'Your server sees what you browse and play, along with this device\'s network address. TMDB receives your server\'s requests for film details and Watch Providers. Posters and photos load straight from TMDB\'s image servers, so TMDB also sees this device\'s network address. Open movies stream straight from the Blender Foundation\'s video server, which sees this device\'s network address. The app sends nothing to its developer.'**
  String get consentServerSeesBody;

  /// No description provided for @consentGoingBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Going back'**
  String get consentGoingBackTitle;

  /// No description provided for @consentGoingBackBody.
  ///
  /// In en, this message translates to:
  /// **'You can return to Demo at any time with the Demo / Cinema switch next to the logo. Your Demo progress stays where you left it.'**
  String get consentGoingBackBody;

  /// No description provided for @consentStayInDemo.
  ///
  /// In en, this message translates to:
  /// **'Stay in Demo'**
  String get consentStayInDemo;

  /// No description provided for @consentContinue.
  ///
  /// In en, this message translates to:
  /// **'I understand, continue'**
  String get consentContinue;

  /// No description provided for @selfHostTitle.
  ///
  /// In en, this message translates to:
  /// **'Cinema runs on your own server'**
  String get selfHostTitle;

  /// No description provided for @selfHostStep1.
  ///
  /// In en, this message translates to:
  /// **'1. Run the Filmbuster server on a computer at home.'**
  String get selfHostStep1;

  /// No description provided for @selfHostStep2.
  ///
  /// In en, this message translates to:
  /// **'2. Open the Filmbuster page that your server serves.'**
  String get selfHostStep2;

  /// No description provided for @selfHostStep3.
  ///
  /// In en, this message translates to:
  /// **'3. Choose Cinema there.'**
  String get selfHostStep3;

  /// No description provided for @selfHostGuideLink.
  ///
  /// In en, this message translates to:
  /// **'Read the self-hosting guide'**
  String get selfHostGuideLink;

  /// No description provided for @selfHostAppsLink.
  ///
  /// In en, this message translates to:
  /// **'Build the Android and macOS apps'**
  String get selfHostAppsLink;

  /// No description provided for @connectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect your server'**
  String get connectTitle;

  /// No description provided for @connectSameOriginBody.
  ///
  /// In en, this message translates to:
  /// **'Connecting to the Filmbuster server hosting this page.'**
  String get connectSameOriginBody;

  /// No description provided for @connectEnterAddressBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the address of your Filmbuster server. It must be reachable from this device.'**
  String get connectEnterAddressBody;

  /// No description provided for @connectServerAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get connectServerAddressLabel;

  /// No description provided for @connectServerAddressHint.
  ///
  /// In en, this message translates to:
  /// **'https://media.home.arpa'**
  String get connectServerAddressHint;

  /// No description provided for @connectServerAddressHelper.
  ///
  /// In en, this message translates to:
  /// **'Use https. Plain http works only for addresses on your home network.'**
  String get connectServerAddressHelper;

  /// No description provided for @serverAddressEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your server\'s address.'**
  String get serverAddressEmpty;

  /// No description provided for @serverAddressMalformed.
  ///
  /// In en, this message translates to:
  /// **'This doesn\'t look like a web address. Example: https://media.home.arpa'**
  String get serverAddressMalformed;

  /// No description provided for @serverAddressPublicHttp.
  ///
  /// In en, this message translates to:
  /// **'Use https for servers outside your home network.'**
  String get serverAddressPublicHttp;

  /// No description provided for @serverAddressQuery.
  ///
  /// In en, this message translates to:
  /// **'Remove everything after ? or #.'**
  String get serverAddressQuery;

  /// No description provided for @serverFeatureOpenMovies.
  ///
  /// In en, this message translates to:
  /// **'Open movies'**
  String get serverFeatureOpenMovies;

  /// No description provided for @serverFeaturePublicDomain.
  ///
  /// In en, this message translates to:
  /// **'Public domain'**
  String get serverFeaturePublicDomain;

  /// No description provided for @serverFeatureLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get serverFeatureLibrary;

  /// No description provided for @serverFeatureCatalogue.
  ///
  /// In en, this message translates to:
  /// **'TMDB catalogue'**
  String get serverFeatureCatalogue;

  /// No description provided for @connectAction.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connectAction;

  /// No description provided for @connectBackToDemo.
  ///
  /// In en, this message translates to:
  /// **'Back to Demo'**
  String get connectBackToDemo;

  /// No description provided for @connectGuideLink.
  ///
  /// In en, this message translates to:
  /// **'How to set up a server'**
  String get connectGuideLink;

  /// No description provided for @connectStepReaching.
  ///
  /// In en, this message translates to:
  /// **'Reaching the server'**
  String get connectStepReaching;

  /// No description provided for @connectStepCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Reading what it can do'**
  String get connectStepCapabilities;

  /// No description provided for @connectAnnounceConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to {host}'**
  String connectAnnounceConnected(String host);

  /// No description provided for @probeUnreachableTitle.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server'**
  String get probeUnreachableTitle;

  /// No description provided for @probeUnreachableBody.
  ///
  /// In en, this message translates to:
  /// **'Check the address and that the server is running. On a phone, make sure you\'re on the same network or VPN as the server.'**
  String get probeUnreachableBody;

  /// No description provided for @probeTlsTitle.
  ///
  /// In en, this message translates to:
  /// **'The server\'s certificate isn\'t trusted'**
  String get probeTlsTitle;

  /// No description provided for @probeTlsBody.
  ///
  /// In en, this message translates to:
  /// **'The connection was stopped to keep it private. Install a valid certificate on the server, or trust it on this device.'**
  String get probeTlsBody;

  /// No description provided for @probeLocalNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Filmbuster can\'t use your local network'**
  String get probeLocalNetworkTitle;

  /// No description provided for @probeLocalNetworkBody.
  ///
  /// In en, this message translates to:
  /// **'Allow Local Network for Filmbuster in Settings › Privacy & Security, then try again.'**
  String get probeLocalNetworkBody;

  /// No description provided for @probePlainHttpTitle.
  ///
  /// In en, this message translates to:
  /// **'This device blocks plain http'**
  String get probePlainHttpTitle;

  /// No description provided for @probePlainHttpBody.
  ///
  /// In en, this message translates to:
  /// **'Use https for this server.'**
  String get probePlainHttpBody;

  /// No description provided for @probeWrongServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t a Filmbuster server'**
  String get probeWrongServiceTitle;

  /// No description provided for @probeWrongServiceBody.
  ///
  /// In en, this message translates to:
  /// **'Something answered at this address, but it isn\'t Filmbuster. Check the port and path.'**
  String get probeWrongServiceBody;

  /// No description provided for @probeVersionTooOldTitle.
  ///
  /// In en, this message translates to:
  /// **'Your server needs an update'**
  String get probeVersionTooOldTitle;

  /// No description provided for @probeVersionTooOldBody.
  ///
  /// In en, this message translates to:
  /// **'This app needs server version 1.2 or newer. Your server reports {version}.'**
  String probeVersionTooOldBody(String version);

  /// No description provided for @probeOlderVersionFallback.
  ///
  /// In en, this message translates to:
  /// **'an older version'**
  String get probeOlderVersionFallback;

  /// No description provided for @probeRefusedDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'The server refused this device'**
  String get probeRefusedDeviceTitle;

  /// No description provided for @probeRefusedDeviceBody.
  ///
  /// In en, this message translates to:
  /// **'The server accepts only devices on its own network. Connect through your home network or VPN.'**
  String get probeRefusedDeviceBody;

  /// No description provided for @probeOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get probeOfflineTitle;

  /// No description provided for @probeOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Connect this device to a network, then try again.'**
  String get probeOfflineBody;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get aboutServerTitle;

  /// No description provided for @aboutServerNoAddress.
  ///
  /// In en, this message translates to:
  /// **'No server address configured.'**
  String get aboutServerNoAddress;

  /// No description provided for @aboutServerConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get aboutServerConnected;

  /// No description provided for @aboutServerConnectedWithFeatures.
  ///
  /// In en, this message translates to:
  /// **'Connected · {features}'**
  String aboutServerConnectedWithFeatures(String features);

  /// No description provided for @aboutServerNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get aboutServerNotConnected;

  /// No description provided for @aboutServerChange.
  ///
  /// In en, this message translates to:
  /// **'Change server'**
  String get aboutServerChange;

  /// No description provided for @aboutServerSwitchToDemo.
  ///
  /// In en, this message translates to:
  /// **'Switch to Demo'**
  String get aboutServerSwitchToDemo;

  /// No description provided for @homeContinueWatching.
  ///
  /// In en, this message translates to:
  /// **'Continue watching'**
  String get homeContinueWatching;

  /// No description provided for @detailResumeFrom.
  ///
  /// In en, this message translates to:
  /// **'Resume from {time}'**
  String detailResumeFrom(String time);

  /// No description provided for @detailResumeSemantic.
  ///
  /// In en, this message translates to:
  /// **'Resume {title} from {time}'**
  String detailResumeSemantic(String title, String time);

  /// No description provided for @detailStartOver.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get detailStartOver;

  /// No description provided for @detailStartOverSemantic.
  ///
  /// In en, this message translates to:
  /// **'Start {title} over'**
  String detailStartOverSemantic(String title);

  /// No description provided for @detailOtherSources.
  ///
  /// In en, this message translates to:
  /// **'Other sources'**
  String get detailOtherSources;

  /// No description provided for @detailChooseSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a source'**
  String get detailChooseSourceTitle;

  /// No description provided for @detailConvertedForDevice.
  ///
  /// In en, this message translates to:
  /// **'Converted for this device'**
  String get detailConvertedForDevice;

  /// No description provided for @detailWhereToWatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Where to watch'**
  String get detailWhereToWatchTitle;

  /// No description provided for @detailRegionButton.
  ///
  /// In en, this message translates to:
  /// **'Region: {region}'**
  String detailRegionButton(String region);

  /// No description provided for @detailChooseRegionTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose region'**
  String get detailChooseRegionTitle;

  /// No description provided for @detailFilterRegionsHint.
  ///
  /// In en, this message translates to:
  /// **'Filter regions'**
  String get detailFilterRegionsHint;

  /// No description provided for @detailProviderStream.
  ///
  /// In en, this message translates to:
  /// **'Stream'**
  String get detailProviderStream;

  /// No description provided for @detailProviderFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get detailProviderFree;

  /// No description provided for @detailProviderAds.
  ///
  /// In en, this message translates to:
  /// **'With ads'**
  String get detailProviderAds;

  /// No description provided for @detailProviderRent.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get detailProviderRent;

  /// No description provided for @detailProviderBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get detailProviderBuy;

  /// No description provided for @detailSeeAllOnTmdb.
  ///
  /// In en, this message translates to:
  /// **'See all options on TMDB'**
  String get detailSeeAllOnTmdb;

  /// No description provided for @detailJustWatchAttribution.
  ///
  /// In en, this message translates to:
  /// **'Availability data by JustWatch'**
  String get detailJustWatchAttribution;

  /// No description provided for @detailNotAvailableInRegion.
  ///
  /// In en, this message translates to:
  /// **'Not available to stream in {region}.'**
  String detailNotAvailableInRegion(String region);

  /// No description provided for @detailChangeRegion.
  ///
  /// In en, this message translates to:
  /// **'Change region'**
  String get detailChangeRegion;

  /// No description provided for @detailWatchProvidersError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load where to watch.'**
  String get detailWatchProvidersError;

  /// No description provided for @detailWatchTrailer.
  ///
  /// In en, this message translates to:
  /// **'Watch trailer'**
  String get detailWatchTrailer;

  /// No description provided for @playerQualityTitle.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get playerQualityTitle;

  /// No description provided for @playerQualityAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get playerQualityAuto;

  /// No description provided for @playerQuality1080p.
  ///
  /// In en, this message translates to:
  /// **'1080p (8 Mbps)'**
  String get playerQuality1080p;

  /// No description provided for @playerQuality720p.
  ///
  /// In en, this message translates to:
  /// **'720p (4 Mbps)'**
  String get playerQuality720p;

  /// No description provided for @playerQuality480p.
  ///
  /// In en, this message translates to:
  /// **'480p (1.5 Mbps)'**
  String get playerQuality480p;

  /// No description provided for @playerAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get playerAudioTitle;

  /// No description provided for @playerSubtitlesTitle.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get playerSubtitlesTitle;

  /// No description provided for @playerSubtitlesOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get playerSubtitlesOff;

  /// No description provided for @playerVrLabel.
  ///
  /// In en, this message translates to:
  /// **'VR'**
  String get playerVrLabel;

  /// No description provided for @playerPipLabel.
  ///
  /// In en, this message translates to:
  /// **'Picture in picture'**
  String get playerPipLabel;

  /// No description provided for @playerFullscreenLabel.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get playerFullscreenLabel;

  /// No description provided for @playerExitFullscreenLabel.
  ///
  /// In en, this message translates to:
  /// **'Exit fullscreen'**
  String get playerExitFullscreenLabel;

  /// No description provided for @playerWaitingFileReady.
  ///
  /// In en, this message translates to:
  /// **'Getting the file ready…'**
  String get playerWaitingFileReady;

  /// No description provided for @playerWaitingNetwork.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the network…'**
  String get playerWaitingNetwork;

  /// No description provided for @playerReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get playerReconnecting;

  /// No description provided for @playerErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Playback error'**
  String get playerErrorTitle;

  /// No description provided for @modeGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'App mode'**
  String get modeGroupLabel;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get commonLoading;

  /// No description provided for @commonNoPoster.
  ///
  /// In en, this message translates to:
  /// **'No poster'**
  String get commonNoPoster;

  /// No description provided for @commonGoBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get commonGoBack;

  /// No description provided for @metaMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String metaMinutes(int minutes);

  /// No description provided for @carouselPosition.
  ///
  /// In en, this message translates to:
  /// **'Featured film'**
  String get carouselPosition;

  /// No description provided for @carouselSlide.
  ///
  /// In en, this message translates to:
  /// **'{index} of {count}'**
  String carouselSlide(int index, int count);

  /// No description provided for @carouselPause.
  ///
  /// In en, this message translates to:
  /// **'Pause featured films'**
  String get carouselPause;

  /// No description provided for @carouselResume.
  ///
  /// In en, this message translates to:
  /// **'Play featured films'**
  String get carouselResume;

  /// No description provided for @carouselPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous film'**
  String get carouselPrevious;

  /// No description provided for @carouselNext.
  ///
  /// In en, this message translates to:
  /// **'Next film'**
  String get carouselNext;

  /// No description provided for @carouselOpenFilm.
  ///
  /// In en, this message translates to:
  /// **'Open {title}'**
  String carouselOpenFilm(String title);

  /// No description provided for @carouselShowFilm.
  ///
  /// In en, this message translates to:
  /// **'Show {title}'**
  String carouselShowFilm(String title);

  /// No description provided for @homeFilmDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get homeFilmDetails;

  /// No description provided for @homeNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get homeNext;

  /// No description provided for @fileSizeMegabytes.
  ///
  /// In en, this message translates to:
  /// **'{count} MB'**
  String fileSizeMegabytes(int count);

  /// No description provided for @fileSizeGigabytes.
  ///
  /// In en, this message translates to:
  /// **'{count} GB'**
  String fileSizeGigabytes(double count);

  /// No description provided for @homeRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh catalogue'**
  String get homeRefresh;

  /// No description provided for @homeOpenMovies.
  ///
  /// In en, this message translates to:
  /// **'Open movies'**
  String get homeOpenMovies;

  /// No description provided for @homePopular.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get homePopular;

  /// No description provided for @homeTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get homeTopRated;

  /// No description provided for @homeTrending.
  ///
  /// In en, this message translates to:
  /// **'Trending today'**
  String get homeTrending;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show yet'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'The catalogue came back empty. Try again in a moment.'**
  String get homeEmptyBody;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Film title'**
  String get searchHint;

  /// No description provided for @searchSubmit.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get searchSubmit;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClear;

  /// No description provided for @searchReset.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchReset;

  /// No description provided for @searchUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Search is unavailable'**
  String get searchUnavailable;

  /// No description provided for @searchEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Enter a film title'**
  String get searchEmptyBody;

  /// No description provided for @searchNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get searchNoResultsTitle;

  /// No description provided for @searchNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Check the title or enter another one.'**
  String get searchNoResultsBody;

  /// No description provided for @searchResultCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} film found} other{{count} films found}}'**
  String searchResultCount(int count);

  /// No description provided for @searchNeedsServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect your server to search'**
  String get searchNeedsServerTitle;

  /// No description provided for @searchNeedsServerBody.
  ///
  /// In en, this message translates to:
  /// **'Go to Home to enter the address of your Filmbuster server.'**
  String get searchNeedsServerBody;

  /// No description provided for @detailNoOverview.
  ///
  /// In en, this message translates to:
  /// **'No description.'**
  String get detailNoOverview;

  /// No description provided for @detailCrewTitle.
  ///
  /// In en, this message translates to:
  /// **'Film crew'**
  String get detailCrewTitle;

  /// No description provided for @detailCastAndCrewTitle.
  ///
  /// In en, this message translates to:
  /// **'Cast and crew'**
  String get detailCastAndCrewTitle;

  /// No description provided for @detailSimilarTitle.
  ///
  /// In en, this message translates to:
  /// **'You might like'**
  String get detailSimilarTitle;

  /// No description provided for @detailSourcesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sources are unavailable.'**
  String get detailSourcesUnavailable;

  /// No description provided for @detailNoSources.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to play for this film yet.'**
  String get detailNoSources;

  /// No description provided for @detailRetrySources.
  ///
  /// In en, this message translates to:
  /// **'Retry loading sources'**
  String get detailRetrySources;

  /// No description provided for @detailLicenseLink.
  ///
  /// In en, this message translates to:
  /// **'License: {name}'**
  String detailLicenseLink(String name);

  /// No description provided for @detailSourceLink.
  ///
  /// In en, this message translates to:
  /// **'Source: {name}'**
  String detailSourceLink(String name);

  /// No description provided for @attributionModified.
  ///
  /// In en, this message translates to:
  /// **'Poster and still cropped and resized.'**
  String get attributionModified;

  /// No description provided for @personFilmography.
  ///
  /// In en, this message translates to:
  /// **'Filmography'**
  String get personFilmography;

  /// No description provided for @personNoFilms.
  ///
  /// In en, this message translates to:
  /// **'No films listed.'**
  String get personNoFilms;

  /// No description provided for @playerPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playerPlay;

  /// No description provided for @playerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get playerPause;

  /// No description provided for @playerSeek.
  ///
  /// In en, this message translates to:
  /// **'Seek'**
  String get playerSeek;

  /// No description provided for @playerSkipBack.
  ///
  /// In en, this message translates to:
  /// **'Back {seconds} seconds'**
  String playerSkipBack(int seconds);

  /// No description provided for @playerSkipForward.
  ///
  /// In en, this message translates to:
  /// **'Forward {seconds} seconds'**
  String playerSkipForward(int seconds);

  /// No description provided for @playerElapsed.
  ///
  /// In en, this message translates to:
  /// **'{position} of {duration}'**
  String playerElapsed(String position, String duration);

  /// No description provided for @playerShowControls.
  ///
  /// In en, this message translates to:
  /// **'Show player controls'**
  String get playerShowControls;

  /// No description provided for @playerQualityButton.
  ///
  /// In en, this message translates to:
  /// **'Quality: {quality}'**
  String playerQualityButton(String quality);

  /// No description provided for @playerTrackNumber.
  ///
  /// In en, this message translates to:
  /// **'Track {number}'**
  String playerTrackNumber(int number);

  /// No description provided for @playerTrackLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language: {language}'**
  String playerTrackLanguage(String language);

  /// No description provided for @playerLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the film'**
  String get playerLoading;

  /// No description provided for @playerBuffering.
  ///
  /// In en, this message translates to:
  /// **'Buffering…'**
  String get playerBuffering;

  /// No description provided for @playerErrorNoSource.
  ///
  /// In en, this message translates to:
  /// **'No playable source was provided for this film.'**
  String get playerErrorNoSource;

  /// No description provided for @playerErrorNoUrl.
  ///
  /// In en, this message translates to:
  /// **'The server returned no playable address for this source.'**
  String get playerErrorNoUrl;

  /// No description provided for @playerErrorNeverStarted.
  ///
  /// In en, this message translates to:
  /// **'This source never started playing. Try another one.'**
  String get playerErrorNeverStarted;

  /// No description provided for @playerErrorSourceStalled.
  ///
  /// In en, this message translates to:
  /// **'This source stopped responding. Try another one.'**
  String get playerErrorSourceStalled;

  /// No description provided for @playerErrorStalled.
  ///
  /// In en, this message translates to:
  /// **'The player stopped responding. Reconnecting.'**
  String get playerErrorStalled;

  /// No description provided for @playerErrorQualitySwitch.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t switch. Playing {quality}'**
  String playerErrorQualitySwitch(String quality);

  /// No description provided for @playerErrorLoad.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the film'**
  String get playerErrorLoad;

  /// No description provided for @vrChooseEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Choose your environment'**
  String get vrChooseEnvironment;

  /// No description provided for @vrBlackScreen.
  ///
  /// In en, this message translates to:
  /// **'Black screen'**
  String get vrBlackScreen;

  /// No description provided for @vrSpatial.
  ///
  /// In en, this message translates to:
  /// **'Spatial'**
  String get vrSpatial;

  /// No description provided for @vrEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter VR'**
  String get vrEnter;

  /// No description provided for @vrDimming.
  ///
  /// In en, this message translates to:
  /// **'Background dimming'**
  String get vrDimming;

  /// No description provided for @vrBright.
  ///
  /// In en, this message translates to:
  /// **'Bright'**
  String get vrBright;

  /// No description provided for @vrDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get vrDark;

  /// No description provided for @vrRecenter.
  ///
  /// In en, this message translates to:
  /// **'Recenter'**
  String get vrRecenter;

  /// No description provided for @vrDimmingLevel.
  ///
  /// In en, this message translates to:
  /// **'Dimming: {percent}%'**
  String vrDimmingLevel(int percent);

  /// No description provided for @vrHoldToExit.
  ///
  /// In en, this message translates to:
  /// **'Hold to exit…'**
  String get vrHoldToExit;

  /// No description provided for @vrCameraPermission.
  ///
  /// In en, this message translates to:
  /// **'Camera permission required. Tap to open settings.'**
  String get vrCameraPermission;

  /// No description provided for @aboutDataSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Data source'**
  String get aboutDataSourceTitle;

  /// No description provided for @aboutTmdbLink.
  ///
  /// In en, this message translates to:
  /// **'The Movie Database website'**
  String get aboutTmdbLink;

  /// No description provided for @aboutOpenMoviesTitle.
  ///
  /// In en, this message translates to:
  /// **'Open movies'**
  String get aboutOpenMoviesTitle;

  /// No description provided for @aboutOpenMoviesBody.
  ///
  /// In en, this message translates to:
  /// **'Blender Foundation films play from their public releases. Posters and stills are cropped and resized.'**
  String get aboutOpenMoviesBody;

  /// No description provided for @aboutDirectedBy.
  ///
  /// In en, this message translates to:
  /// **'Directed by {name}'**
  String aboutDirectedBy(String name);

  /// No description provided for @aboutSourceLink.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get aboutSourceLink;

  /// No description provided for @aboutLicenseLink.
  ///
  /// In en, this message translates to:
  /// **'License {name}'**
  String aboutLicenseLink(String name);

  /// No description provided for @aboutLicensesTitle.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get aboutLicensesTitle;

  /// No description provided for @aboutOpenSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get aboutOpenSourceLicenses;

  /// The running app's version and build number.
  ///
  /// In en, this message translates to:
  /// **'Version {version} ({build})'**
  String aboutVersion(String version, String build);

  /// No description provided for @aboutDiagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get aboutDiagnosticsTitle;

  /// No description provided for @aboutDiagnosticsBody.
  ///
  /// In en, this message translates to:
  /// **'The app keeps its recent log on this device only. Copy it to attach to a bug report.'**
  String get aboutDiagnosticsBody;

  /// No description provided for @aboutCopyLog.
  ///
  /// In en, this message translates to:
  /// **'Copy app log'**
  String get aboutCopyLog;

  /// No description provided for @aboutLogCopied.
  ///
  /// In en, this message translates to:
  /// **'App log copied'**
  String get aboutLogCopied;

  /// No description provided for @aboutLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'The app log is empty'**
  String get aboutLogEmpty;

  /// No description provided for @aboutLogCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t copy the app log'**
  String get aboutLogCopyFailed;

  /// No description provided for @failureNetwork.
  ///
  /// In en, this message translates to:
  /// **'Cannot connect to the server. Check your connection.'**
  String get failureNetwork;

  /// No description provided for @failureTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to answer. Try again.'**
  String get failureTimeout;

  /// No description provided for @failureServer.
  ///
  /// In en, this message translates to:
  /// **'Server error. Try again later.'**
  String get failureServer;

  /// No description provided for @failureForbidden.
  ///
  /// In en, this message translates to:
  /// **'The server denied access.'**
  String get failureForbidden;

  /// No description provided for @failureNotFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing was found here.'**
  String get failureNotFound;

  /// No description provided for @failureMovieNotFound.
  ///
  /// In en, this message translates to:
  /// **'Film not found.'**
  String get failureMovieNotFound;

  /// No description provided for @failurePersonNotFound.
  ///
  /// In en, this message translates to:
  /// **'Person not found.'**
  String get failurePersonNotFound;

  /// No description provided for @failureValidation.
  ///
  /// In en, this message translates to:
  /// **'Invalid request. Check what you entered.'**
  String get failureValidation;

  /// No description provided for @failureParsing.
  ///
  /// In en, this message translates to:
  /// **'Unexpected answer from the server.'**
  String get failureParsing;

  /// No description provided for @failureUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get failureUnknown;

  /// No description provided for @genreAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get genreAction;

  /// No description provided for @genreAdventure.
  ///
  /// In en, this message translates to:
  /// **'Adventure'**
  String get genreAdventure;

  /// No description provided for @genreAnimation.
  ///
  /// In en, this message translates to:
  /// **'Animation'**
  String get genreAnimation;

  /// No description provided for @genreComedy.
  ///
  /// In en, this message translates to:
  /// **'Comedy'**
  String get genreComedy;

  /// No description provided for @genreCrime.
  ///
  /// In en, this message translates to:
  /// **'Crime'**
  String get genreCrime;

  /// No description provided for @genreDocumentary.
  ///
  /// In en, this message translates to:
  /// **'Documentary'**
  String get genreDocumentary;

  /// No description provided for @genreDrama.
  ///
  /// In en, this message translates to:
  /// **'Drama'**
  String get genreDrama;

  /// No description provided for @genreFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get genreFamily;

  /// No description provided for @genreFantasy.
  ///
  /// In en, this message translates to:
  /// **'Fantasy'**
  String get genreFantasy;

  /// No description provided for @genreHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get genreHistory;

  /// No description provided for @genreHorror.
  ///
  /// In en, this message translates to:
  /// **'Horror'**
  String get genreHorror;

  /// No description provided for @genreMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get genreMusic;

  /// No description provided for @genreMystery.
  ///
  /// In en, this message translates to:
  /// **'Mystery'**
  String get genreMystery;

  /// No description provided for @genreRomance.
  ///
  /// In en, this message translates to:
  /// **'Romance'**
  String get genreRomance;

  /// No description provided for @genreScienceFiction.
  ///
  /// In en, this message translates to:
  /// **'Science Fiction'**
  String get genreScienceFiction;

  /// No description provided for @genreTvMovie.
  ///
  /// In en, this message translates to:
  /// **'TV Movie'**
  String get genreTvMovie;

  /// No description provided for @genreThriller.
  ///
  /// In en, this message translates to:
  /// **'Thriller'**
  String get genreThriller;

  /// No description provided for @genreWar.
  ///
  /// In en, this message translates to:
  /// **'War'**
  String get genreWar;

  /// No description provided for @genreWestern.
  ///
  /// In en, this message translates to:
  /// **'Western'**
  String get genreWestern;

  /// No description provided for @genreShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get genreShort;

  /// No description provided for @jobDirector.
  ///
  /// In en, this message translates to:
  /// **'Director'**
  String get jobDirector;

  /// No description provided for @jobScreenplay.
  ///
  /// In en, this message translates to:
  /// **'Screenplay'**
  String get jobScreenplay;

  /// No description provided for @jobWriter.
  ///
  /// In en, this message translates to:
  /// **'Writer'**
  String get jobWriter;

  /// No description provided for @jobProducer.
  ///
  /// In en, this message translates to:
  /// **'Producer'**
  String get jobProducer;

  /// No description provided for @jobExecutiveProducer.
  ///
  /// In en, this message translates to:
  /// **'Executive Producer'**
  String get jobExecutiveProducer;

  /// No description provided for @jobOriginalMusicComposer.
  ///
  /// In en, this message translates to:
  /// **'Original Music Composer'**
  String get jobOriginalMusicComposer;

  /// No description provided for @jobDirectorofPhotography.
  ///
  /// In en, this message translates to:
  /// **'Director of Photography'**
  String get jobDirectorofPhotography;

  /// No description provided for @jobEditor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get jobEditor;

  /// No description provided for @jobNovel.
  ///
  /// In en, this message translates to:
  /// **'Novel'**
  String get jobNovel;

  /// No description provided for @jobStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get jobStory;

  /// No description provided for @jobCharacters.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get jobCharacters;

  /// No description provided for @departmentActing.
  ///
  /// In en, this message translates to:
  /// **'Actor'**
  String get departmentActing;

  /// No description provided for @departmentDirecting.
  ///
  /// In en, this message translates to:
  /// **'Director'**
  String get departmentDirecting;

  /// No description provided for @departmentWriting.
  ///
  /// In en, this message translates to:
  /// **'Writer'**
  String get departmentWriting;

  /// No description provided for @departmentProduction.
  ///
  /// In en, this message translates to:
  /// **'Producer'**
  String get departmentProduction;

  /// No description provided for @departmentSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get departmentSound;

  /// No description provided for @departmentCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get departmentCamera;

  /// No description provided for @departmentEditing.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get departmentEditing;

  /// No description provided for @playerSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String playerSeconds(int seconds);

  /// No description provided for @vrTitle.
  ///
  /// In en, this message translates to:
  /// **'VR cinema'**
  String get vrTitle;

  /// No description provided for @vrGestureHint.
  ///
  /// In en, this message translates to:
  /// **'Tilt to seek · Double-tap to recenter · Hold to exit'**
  String get vrGestureHint;

  /// No description provided for @vrBlackScreenHint.
  ///
  /// In en, this message translates to:
  /// **'Pure dark theater for maximum contrast'**
  String get vrBlackScreenHint;

  /// No description provided for @vrSpatialHint.
  ///
  /// In en, this message translates to:
  /// **'Live camera passthrough around the screen'**
  String get vrSpatialHint;

  /// No description provided for @searchRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get searchRecentTitle;

  /// No description provided for @searchClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClearHistory;

  /// No description provided for @searchCorrectedNotice.
  ///
  /// In en, this message translates to:
  /// **'Showing results for “{query}”'**
  String searchCorrectedNotice(String query);

  /// No description provided for @searchVoiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Voice search'**
  String get searchVoiceLabel;

  /// No description provided for @searchKeyboardLabel.
  ///
  /// In en, this message translates to:
  /// **'On-screen keyboard'**
  String get searchKeyboardLabel;

  /// No description provided for @keyboardSpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get keyboardSpace;

  /// No description provided for @keyboardClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get keyboardClear;

  /// No description provided for @keyboardBackspace.
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get keyboardBackspace;

  /// No description provided for @voiceSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice search'**
  String get voiceSearchTitle;

  /// No description provided for @voiceSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Say a movie title…'**
  String get voiceSearchHint;

  /// No description provided for @voiceSearchListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get voiceSearchListening;

  /// No description provided for @voiceSearchRequestingPermission.
  ///
  /// In en, this message translates to:
  /// **'Requesting microphone access…'**
  String get voiceSearchRequestingPermission;

  /// No description provided for @voiceSearchProcessing.
  ///
  /// In en, this message translates to:
  /// **'Recognizing…'**
  String get voiceSearchProcessing;

  /// No description provided for @voiceSearchNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'No speech detected. Try again.'**
  String get voiceSearchNoSpeech;

  /// No description provided for @voiceSearchPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required for voice search.'**
  String get voiceSearchPermissionDenied;

  /// No description provided for @voiceSearchUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice search is unavailable on this device. Use text search instead.'**
  String get voiceSearchUnavailable;

  /// No description provided for @voiceSearchError.
  ///
  /// In en, this message translates to:
  /// **'Voice recognition failed. Try again.'**
  String get voiceSearchError;

  /// No description provided for @voiceSearchStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get voiceSearchStop;

  /// No description provided for @voiceSearchApply.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get voiceSearchApply;

  /// No description provided for @voiceSearchPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Audio is processed by your device or browser speech service and is not stored.'**
  String get voiceSearchPrivacyNote;

  /// No description provided for @tabFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get tabFavorites;

  /// No description provided for @tabHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get tabHistory;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @favoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoritesTitle;

  /// No description provided for @favoritesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get favoritesAdd;

  /// No description provided for @favoritesRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get favoritesRemove;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get favoritesEmptyTitle;

  /// No description provided for @favoritesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on any film page to keep it here.'**
  String get favoritesEmptyBody;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Watch history'**
  String get historyTitle;

  /// No description provided for @historyClear.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get historyClear;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No watch history'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Films you watch will appear here so you can pick up where you left off.'**
  String get historyEmptyBody;

  /// No description provided for @historyRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from history'**
  String get historyRemove;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageTitle;

  /// No description provided for @settingsLanguageDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose the interface language.'**
  String get settingsLanguageDescription;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEn;

  /// No description provided for @settingsLanguageRu.
  ///
  /// In en, this message translates to:
  /// **'Русский'**
  String get settingsLanguageRu;

  /// No description provided for @settingsPlaybackTitle.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get settingsPlaybackTitle;

  /// No description provided for @settingsAutoplayShowcase.
  ///
  /// In en, this message translates to:
  /// **'Autoplay featured showcase'**
  String get settingsAutoplayShowcase;

  /// No description provided for @settingsReducedMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce animations'**
  String get settingsReducedMotion;

  /// No description provided for @settingsServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Cinema server'**
  String get settingsServerTitle;

  /// No description provided for @playerStageConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to server…'**
  String get playerStageConnecting;

  /// No description provided for @playerStagePreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing video stream…'**
  String get playerStagePreparing;

  /// No description provided for @playerStageBuffering.
  ///
  /// In en, this message translates to:
  /// **'Buffering first frames…'**
  String get playerStageBuffering;

  /// No description provided for @playerStageReady.
  ///
  /// In en, this message translates to:
  /// **'Starting playback…'**
  String get playerStageReady;

  /// No description provided for @playerFactEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Did you know?'**
  String get playerFactEyebrow;

  /// No description provided for @playerFactSourceKinopoisk.
  ///
  /// In en, this message translates to:
  /// **'Kinopoisk'**
  String get playerFactSourceKinopoisk;

  /// No description provided for @playerFactSourceImdb.
  ///
  /// In en, this message translates to:
  /// **'IMDb'**
  String get playerFactSourceImdb;

  /// No description provided for @playerFactSourceWikipedia.
  ///
  /// In en, this message translates to:
  /// **'Film facts'**
  String get playerFactSourceWikipedia;

  /// No description provided for @playerFactSourceTmdb.
  ///
  /// In en, this message translates to:
  /// **'About the film'**
  String get playerFactSourceTmdb;

  /// No description provided for @playerAirPlayLabel.
  ///
  /// In en, this message translates to:
  /// **'AirPlay'**
  String get playerAirPlayLabel;

  /// No description provided for @playerAmbientBlurOn.
  ///
  /// In en, this message translates to:
  /// **'Ambient glow on'**
  String get playerAmbientBlurOn;

  /// No description provided for @playerAmbientBlurOff.
  ///
  /// In en, this message translates to:
  /// **'Ambient glow off'**
  String get playerAmbientBlurOff;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
