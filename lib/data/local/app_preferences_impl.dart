import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/server_address_validator.dart';
import '../../domain/models/app_mode.dart';
import '../../domain/repositories/app_preferences.dart';

/// [AppPreferences] in the platform's key-value store. A stored value of the
/// wrong type or shape reads as if nothing were stored.
class AppPreferencesImpl implements AppPreferences {
  AppPreferencesImpl(this._store);

  final SharedPreferencesAsync _store;

  static const _modeKey = 'app.mode';
  static const _consentVersionKey = 'cinema.consent_version';
  static const _serverAddressKey = 'cinema.server_address';

  static String _positionKey(AppMode mode, int movieId) =>
      'playback_position.${mode.name}.$movieId';

  @override
  Future<AppMode> mode() async {
    final name = await _read<String>(_modeKey);
    return AppMode.values.asNameMap()[name] ?? AppMode.demo;
  }

  @override
  Future<void> setMode(AppMode mode) => _store.setString(_modeKey, mode.name);

  @override
  Future<String?> acceptedConsentVersion() => _read<String>(_consentVersionKey);

  @override
  Future<void> setAcceptedConsentVersion(String version) =>
      _store.setString(_consentVersionKey, version);

  @override
  Future<Uri?> serverAddress() async {
    final stored = await _read<String>(_serverAddressKey);
    final address = stored == null ? null : Uri.tryParse(stored);
    return address != null && _isServerAddress(address) ? address : null;
  }

  @override
  Future<void> setServerAddress(Uri address) async {
    if (!_isServerAddress(address)) {
      throw ArgumentError.value(
        address,
        'address',
        'must be an http or https URL with a host and without credentials, '
            'query or fragment',
      );
    }
    await _store.setString(_serverAddressKey, address.toString());
  }

  @override
  Future<Duration?> playbackPosition(AppMode mode, int movieId) async {
    final milliseconds = await _read<int>(_positionKey(mode, movieId));
    return milliseconds == null || milliseconds < 0
        ? null
        : Duration(milliseconds: milliseconds);
  }

  @override
  Future<void> setPlaybackPosition(
    AppMode mode,
    int movieId,
    Duration position,
  ) => _store.setInt(_positionKey(mode, movieId), position.inMilliseconds);

  @override
  Future<void> clearPlaybackPosition(AppMode mode, int movieId) =>
      _store.remove(_positionKey(mode, movieId));

  /// Reads through `getAll`, because the typed getters throw on a value of
  /// another type.
  Future<T?> _read<T extends Object>(String key) async {
    final value = (await _store.getAll(allowList: {key}))[key];
    return value is T ? value : null;
  }

  static bool _isServerAddress(Uri address) =>
      ServerAddressValidator.validateUri(address) != null;
}
