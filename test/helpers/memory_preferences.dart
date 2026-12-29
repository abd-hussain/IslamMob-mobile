import 'package:preferences/preferences.dart';

/// The app's saved settings, kept in memory.
class MemoryPreferences implements IslamPreferences {
  MemoryPreferences([Map<String, Object>? values]) : values = {...?values};

  final Map<String, Object> values;

  @override
  T getValue<T>({required String key, required T defaultValue}) =>
      values.containsKey(key) ? values[key] as T : defaultValue;

  @override
  Future<void> setValue<T>({required String key, required T value}) async {
    values[key] = value as Object;
  }

  @override
  Future<void> saveMultiValue({required Map<String, dynamic> data}) async {
    for (final entry in data.entries) {
      values[entry.key] = entry.value as Object;
    }
  }

  @override
  bool isKeyExist(String key) => values.containsKey(key);

  @override
  Future<bool> remove(String key) async => values.remove(key) != null;

  @override
  Future<bool> clear() async {
    values.clear();
    return true;
  }
}
