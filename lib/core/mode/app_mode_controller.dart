import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/app_mode.dart';
import '../../domain/models/server_capabilities.dart';
import '../../domain/repositories/app_preferences.dart';
import '../../domain/repositories/cinema_repository.dart';
import '../config/app_config.dart';
import '../utils/server_address_validator.dart';

/// Current Cinema first-entry consent text version.
const String kCinemaConsentVersion = 'cinema-consent-1';

/// Migration version for one-time default-mode updates.
const int kCinemaDefaultMigrationVersion = 1;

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
    bool defaultToCinema = false,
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
       _defaultToCinema = defaultToCinema,
       _sameOriginUri = sameOriginUri;

  final AppPreferences _preferences;
  final ServerProber _prober;
  final ScopeSwitcher _applyScope;
  final bool _isCinemaBlockedOnWeb;
  final bool _isSameOriginWeb;
  final bool _autoStartSameOriginCinema;
  final bool _defaultToCinema;
  final Uri? _sameOriginUri;

  AppMode _mode;
  ServerCapabilities? _capabilities;
  Uri? _serverAddress;
  bool _isSwitching = false;
  bool _isServerConnected;
  ServerProbeFailure? _connectionError;
  int _scopeGeneration = 0;
  String? _acceptedConsentVersion;
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;
  bool _isRetrying = false;
  bool _disposed = false;

  static const List<Duration> _reconnectDelays = [
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 15),
  ];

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
  /// When [defaultToCinema] is true, clean installs and legacy implicit Demo
  /// defaults open in Cinema while keeping explicit user Demo selections intact.
  Future<void> initialize({Uri? fallbackServerUrl}) async {
    final storedConsent = await _preferences.acceptedConsentVersion();
    final savedAddress = await _preferences.serverAddress();

    final meta = switch (_preferences) {
      final ModePreferenceMetadata m => m,
      _ => null,
    };
    final rawMode = meta != null
        ? await meta.rawStoredMode()
        : await _preferences.mode();
    final isExplicit = meta != null && await meta.isModeExplicit();
    final migrationVersion = meta != null
        ? await meta.modeMigrationVersion()
        : kCinemaDefaultMigrationVersion;

    _acceptedConsentVersion = storedConsent;
    final usableSaved =
        savedAddress != null &&
            (!AppConfig.isProduction ||
                !AppConfig.isDisallowedProductionUrl(savedAddress.toString()))
        ? savedAddress
        : null;
    final rawCandidate = _isSameOriginWeb
        ? _sameOriginUri
        : (usableSaved ?? fallbackServerUrl);
    final candidateAddress = rawCandidate == null
        ? null
        : ServerAddressValidator.validateUri(rawCandidate);
    _serverAddress = candidateAddress;

    var effectiveMode = rawMode ?? AppMode.demo;
    var effectiveConsent = storedConsent;

    final shouldApplyCinemaDefault =
        !_isCinemaBlockedOnWeb &&
        ((_defaultToCinema &&
                (rawMode == null ||
                    (!isExplicit &&
                        rawMode == AppMode.demo &&
                        migrationVersion < kCinemaDefaultMigrationVersion))) ||
            (_isSameOriginWeb &&
                _autoStartSameOriginCinema &&
                candidateAddress != null &&
                !isExplicit &&
                storedConsent == null));

    if (shouldApplyCinemaDefault) {
      effectiveMode = AppMode.cinema;
      if (effectiveConsent != kCinemaConsentVersion &&
          (candidateAddress != null || _defaultToCinema)) {
        effectiveConsent = kCinemaConsentVersion;
        _acceptedConsentVersion = kCinemaConsentVersion;
        await _preferences.setAcceptedConsentVersion(kCinemaConsentVersion);
      }
      if (meta != null) {
        await meta.setModeChoice(AppMode.cinema, explicit: false);
        await meta.setModeMigrationVersion(kCinemaDefaultMigrationVersion);
      } else {
        await _preferences.setMode(AppMode.cinema);
      }
    } else if (meta != null &&
        _defaultToCinema &&
        migrationVersion < kCinemaDefaultMigrationVersion) {
      await meta.setModeMigrationVersion(kCinemaDefaultMigrationVersion);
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
        _cancelReconnect();
        await _applyScope(AppMode.cinema, normalizedUri);
        if (!_isSameOriginWeb && usableSaved == null) {
          await _preferences.setServerAddress(normalizedUri);
        }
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
        _scheduleReconnect();
    }
    notifyListeners();
  }

  /// Retries connecting to the active Cinema server without changing saved
  /// preferences or falling back to Demo mode.
  Future<bool> retryConnection() async {
    if (_disposed ||
        _isSwitching ||
        _isRetrying ||
        _mode != AppMode.cinema ||
        _isServerConnected) {
      return _isServerConnected;
    }
    final target = _isSameOriginWeb ? _sameOriginUri : _serverAddress;
    if (target == null) return false;

    _isRetrying = true;
    try {
      final result = await _prober.probe(target);
      if (_disposed || _mode != AppMode.cinema) return false;
      switch (result) {
        case ServerProbeSuccess(:final normalizedUri, :final capabilities):
          _cancelReconnect();
          await _applyScope(AppMode.cinema, normalizedUri);
          if (!_isSameOriginWeb) {
            await _preferences.setServerAddress(normalizedUri);
          }
          _serverAddress = normalizedUri;
          _capabilities = capabilities;
          _isServerConnected = true;
          _connectionError = null;
          _scopeGeneration++;
          notifyListeners();
          return true;
        case final ServerProbeFailure failure:
          _connectionError = failure;
          _scheduleReconnect();
          notifyListeners();
          return false;
      }
    } finally {
      _isRetrying = false;
    }
  }

  /// Retries connecting when the app returns to the foreground while Cinema
  /// mode is disconnected.
  void onAppResumed() {
    if (_disposed || _mode != AppMode.cinema || _isServerConnected) return;
    _cancelReconnect();
    unawaited(retryConnection());
  }

  void _scheduleReconnect() {
    if (_disposed || _mode != AppMode.cinema || _isServerConnected) return;
    if (_reconnectTimer?.isActive ?? false) return;
    final idx = _reconnectAttempt < _reconnectDelays.length
        ? _reconnectAttempt
        : _reconnectDelays.length - 1;
    final delay = _reconnectDelays[idx];
    _reconnectAttempt++;
    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;
      unawaited(retryConnection());
    });
  }

  void _cancelReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _reconnectAttempt = 0;
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelReconnect();
    super.dispose();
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
          _cancelReconnect();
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
            _cancelReconnect();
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
                _cancelReconnect();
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
