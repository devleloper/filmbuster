import 'package:flutter/foundation.dart';

import '../../domain/models/app_mode.dart';
import '../../domain/models/server_capabilities.dart';
import '../../domain/repositories/app_preferences.dart';
import '../../domain/repositories/cinema_repository.dart';
import '../utils/server_address_validator.dart';

/// Current Cinema first-entry consent text version.
const String kCinemaConsentVersion = 'cinema-consent-1';

typedef ScopeSwitcher = Future<void> Function(AppMode mode, Uri? serverUrl);

/// Owns the runtime [AppMode], connected server state, capabilities, and
/// scoped DI lifecycle transitions.
class AppModeController extends ChangeNotifier {
  AppModeController({
    required AppPreferences preferences,
    required ServerProber prober,
    required ScopeSwitcher applyScope,
    AppMode initialMode = AppMode.demo,
    Uri? initialServerAddress,
    bool initialServerConnected = false,
    ServerCapabilities? initialCapabilities,
    bool isCinemaBlockedOnWeb = false,
    bool isSameOriginWeb = false,
    bool autoStartSameOriginCinema = false,
    Uri? sameOriginUri,
  }) : _preferences = preferences,
       _prober = prober,
       _applyScope = applyScope,
       _mode = initialMode,
       _serverAddress = initialServerAddress,
       _isServerConnected = initialServerConnected,
       _capabilities = initialCapabilities,
       _isCinemaBlockedOnWeb = isCinemaBlockedOnWeb,
       _isSameOriginWeb = isSameOriginWeb,
       _autoStartSameOriginCinema = autoStartSameOriginCinema,
       _sameOriginUri = sameOriginUri;

  final AppPreferences _preferences;
  final ServerProber _prober;
  final ScopeSwitcher _applyScope;
  final bool _isCinemaBlockedOnWeb;
  final bool _isSameOriginWeb;
  final bool _autoStartSameOriginCinema;
  final Uri? _sameOriginUri;

  AppMode _mode;
  ServerCapabilities? _capabilities;
  Uri? _serverAddress;
  bool _isSwitching = false;
  bool _isServerConnected;
  ServerProbeFailure? _connectionError;
  int _scopeGeneration = 0;
  String? _acceptedConsentVersion;

  AppMode get mode => _mode;
  ServerCapabilities? get capabilities => _capabilities;
  Uri? get serverAddress => _serverAddress;
  bool get isSwitching => _isSwitching;
  bool get isServerConnected => _isServerConnected;
  ServerProbeFailure? get connectionError => _connectionError;
  int get scopeGeneration => _scopeGeneration;
  String? get acceptedConsentVersion => _acceptedConsentVersion;

  bool get hasCurrentConsent =>
      _acceptedConsentVersion == kCinemaConsentVersion;

  bool get needsServerSetup => _mode == AppMode.cinema && !_isServerConnected;

  bool get isCinemaBlockedOnWeb => _isCinemaBlockedOnWeb;
  bool get isSameOriginWeb => _isSameOriginWeb;
  Uri? get sameOriginUri => _sameOriginUri;

  /// Restores persisted mode, consent version, and server address at startup.
  ///
  /// Cinema is never entered without the current [kCinemaConsentVersion], even
  /// if [AppMode.cinema] was previously stored.
  Future<void> initialize({Uri? fallbackServerUrl}) async {
    final storedMode = await _preferences.mode();
    final storedConsent = await _preferences.acceptedConsentVersion();
    final savedAddress = await _preferences.serverAddress();

    _acceptedConsentVersion = storedConsent;
    final rawCandidate = _isSameOriginWeb
        ? _sameOriginUri
        : (savedAddress ?? fallbackServerUrl);
    final candidateAddress = rawCandidate == null
        ? null
        : ServerAddressValidator.validateUri(rawCandidate);
    _serverAddress = candidateAddress;

    var effectiveMode = storedMode;
    var effectiveConsent = storedConsent;
    if (_isSameOriginWeb &&
        _autoStartSameOriginCinema &&
        candidateAddress != null &&
        storedConsent == null) {
      effectiveMode = AppMode.cinema;
      effectiveConsent = kCinemaConsentVersion;
      _acceptedConsentVersion = kCinemaConsentVersion;
      await _preferences.setAcceptedConsentVersion(kCinemaConsentVersion);
      await _preferences.setMode(AppMode.cinema);
    }

    if (_isCinemaBlockedOnWeb ||
        effectiveMode != AppMode.cinema ||
        effectiveConsent != kCinemaConsentVersion) {
      await _applyScope(AppMode.demo, null);
      _mode = AppMode.demo;
      _capabilities = null;
      _isServerConnected = false;
      _connectionError = null;
      notifyListeners();
      return;
    }

    if (candidateAddress == null) {
      await _applyScope(AppMode.cinema, null);
      _mode = AppMode.cinema;
      _capabilities = null;
      _isServerConnected = false;
      _connectionError = null;
      notifyListeners();
      return;
    }

    final result = await _prober.probe(candidateAddress);
    switch (result) {
      case ServerProbeSuccess(:final normalizedUri, :final capabilities):
        await _applyScope(AppMode.cinema, normalizedUri);
        _mode = AppMode.cinema;
        _serverAddress = normalizedUri;
        _capabilities = capabilities;
        _isServerConnected = true;
        _connectionError = null;
      case final ServerProbeFailure failure:
        await _applyScope(AppMode.cinema, null);
        _mode = AppMode.cinema;
        _capabilities = null;
        _isServerConnected = false;
        _connectionError = failure;
    }
    notifyListeners();
  }

  /// Persists acceptance of the current Cinema consent version.
  Future<void> acceptConsent() async {
    await _preferences.setAcceptedConsentVersion(kCinemaConsentVersion);
    _acceptedConsentVersion = kCinemaConsentVersion;
    notifyListeners();
  }

  /// Switches the active runtime mode and DI scope, persisting the choice and
  /// incrementing [scopeGeneration] so the app subtree rebuilds cleanly.
  Future<void> switchMode(
    AppMode target, {
    Uri? serverUrl,
    ServerCapabilities? capabilities,
  }) async {
    if (_isSwitching) return;
    if (target == AppMode.cinema &&
        (_isCinemaBlockedOnWeb || !hasCurrentConsent)) {
      return;
    }

    _isSwitching = true;
    notifyListeners();

    try {
      switch (target) {
        case AppMode.demo:
          await _applyScope(AppMode.demo, null);
          await _preferences.setMode(AppMode.demo);
          _mode = AppMode.demo;
          _capabilities = null;
          _isServerConnected = false;
          _connectionError = null;
          _scopeGeneration++;
        case AppMode.cinema:
          final rawUrl =
              serverUrl ?? (_isSameOriginWeb ? _sameOriginUri : _serverAddress);
          final effectiveUrl = rawUrl == null
              ? null
              : ServerAddressValidator.validateUri(rawUrl);
          if (rawUrl != null && effectiveUrl == null) {
            // Never connect to or persist an invalid or public-HTTP address.
            return;
          }
          if (effectiveUrl == null) {
            await _applyScope(AppMode.cinema, null);
            await _preferences.setMode(AppMode.cinema);
            _mode = AppMode.cinema;
            _capabilities = null;
            _isServerConnected = false;
            _connectionError = null;
            _scopeGeneration++;
          } else if (capabilities != null) {
            await _applyScope(AppMode.cinema, effectiveUrl);
            if (!_isSameOriginWeb) {
              await _preferences.setServerAddress(effectiveUrl);
            }
            await _preferences.setMode(AppMode.cinema);
            _mode = AppMode.cinema;
            _serverAddress = effectiveUrl;
            _capabilities = capabilities;
            _isServerConnected = true;
            _connectionError = null;
            _scopeGeneration++;
          } else {
            final result = await _prober.probe(effectiveUrl);
            switch (result) {
              case ServerProbeSuccess(
                :final normalizedUri,
                :final capabilities,
              ):
                await _applyScope(AppMode.cinema, normalizedUri);
                if (!_isSameOriginWeb) {
                  await _preferences.setServerAddress(normalizedUri);
                }
                await _preferences.setMode(AppMode.cinema);
                _mode = AppMode.cinema;
                _serverAddress = normalizedUri;
                _capabilities = capabilities;
                _isServerConnected = true;
                _connectionError = null;
                _scopeGeneration++;
              case final ServerProbeFailure failure:
                await _applyScope(AppMode.cinema, null);
                await _preferences.setMode(AppMode.cinema);
                _mode = AppMode.cinema;
                _serverAddress = effectiveUrl;
                _capabilities = null;
                _isServerConnected = false;
                _connectionError = failure;
                _scopeGeneration++;
            }
          }
      }
    } finally {
      _isSwitching = false;
      notifyListeners();
    }
  }

  /// Connects Cinema mode to an already-probed server URL and capabilities.
  Future<void> connectServer(Uri serverUrl, ServerCapabilities capabilities) =>
      switchMode(
        AppMode.cinema,
        serverUrl: serverUrl,
        capabilities: capabilities,
      );
}
