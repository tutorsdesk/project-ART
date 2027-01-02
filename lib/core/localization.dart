import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'prefs_readers.dart';
import 'translate.dart';

export 'translate.dart';

/// Preference key for the UI language. The key and its stored values
/// ('en' and 'bn') predate this file and are kept as they are.
const String kLanguageKey = 'app_language';

/// The current UI language. Screens rebuild through [TdLanguageScope].
final ValueNotifier<String> appLanguage = ValueNotifier<String>(kLangEnglish);

/// Inherited notifier over [appLanguage]. Mounted above the Navigator so
/// every route rebuilds its translated text when the language changes.
class TdLanguageScope extends InheritedNotifier<ValueNotifier<String>> {
  TdLanguageScope({required super.child, super.key})
      : super(notifier: appLanguage);
}

/// Translation helpers for widgets. [tr] and [uiLanguage] register the
/// context for rebuilds, so call them from build methods only.
extension TdLocalization on BuildContext {
  /// The current UI language code ('en' or 'bn').
  String get uiLanguage {
    dependOnInheritedWidgetOfExactType<TdLanguageScope>();
    return appLanguage.value;
  }

  /// [english] in the current UI language.
  String tr(String english) => translateFor(english, uiLanguage);
}

/// Sets and persists the UI language. Unknown codes become English.
Future<void> setAppLanguage(String code) async {
  appLanguage.value = code == kLangBangla ? kLangBangla : kLangEnglish;
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setString(kLanguageKey, appLanguage.value);
}

/// Reads the saved language at startup. Any read failure keeps English.
Future<void> loadLanguagePreference() async {
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String saved = prefs.readString(
      kLanguageKey,
      fallback: kLangEnglish,
    );
    appLanguage.value = saved == kLangBangla ? kLangBangla : kLangEnglish;
  } on Object {
    // Keep the English default when preferences cannot be read.
  }
}
