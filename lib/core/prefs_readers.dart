import 'package:shared_preferences/shared_preferences.dart';

/// Type-checked SharedPreferences readers. Older or corrupt rows with the
/// wrong type fall back to the default instead of throwing a cast error.
extension TdPrefsReaders on SharedPreferences {
  bool readBool(String key, {required bool fallback}) {
    try {
      final Object? value = get(key);
      return value is bool ? value : fallback;
    } on Object {
      return fallback;
    }
  }

  String readString(String key, {required String fallback}) {
    try {
      final Object? value = get(key);
      return value is String ? value : fallback;
    } on Object {
      return fallback;
    }
  }

  int readInt(String key, {required int fallback}) {
    try {
      final Object? value = get(key);
      return value is int ? value : fallback;
    } on Object {
      return fallback;
    }
  }
}
