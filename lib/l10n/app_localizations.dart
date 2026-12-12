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
  /// **'Get the Android and macOS apps'**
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
