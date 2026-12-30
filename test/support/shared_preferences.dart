import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A [SharedPreferencesAsync] that keeps its values in memory, starting from
/// [stored].
class InMemorySharedPreferences extends Fake implements SharedPreferencesAsync {
  InMemorySharedPreferences([Map<String, Object> stored = const {}])
    : _values = Map.of(stored);

  final Map<String, Object> _values;

  @override
  Future<Map<String, Object?>> getAll({Set<String>? allowList}) async => {
    for (final MapEntry(:key, :value) in _values.entries)
      if (allowList == null || allowList.contains(key)) key: value,
  };

  @override
  Future<void> setString(String key, String value) async =>
      _values[key] = value;

  @override
  Future<void> setInt(String key, int value) async => _values[key] = value;

  @override
  Future<void> setBool(String key, bool value) async => _values[key] = value;

  @override
  Future<String?> getString(String key) async => _values[key] as String?;

  @override
  Future<int?> getInt(String key) async => _values[key] as int?;

  @override
  Future<bool?> getBool(String key) async => _values[key] as bool?;

  @override
  Future<void> remove(String key) async => _values.remove(key);
}
