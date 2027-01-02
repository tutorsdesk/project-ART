import 'bn_strings.dart';

/// Language codes. 'en' is the default; 'bn' selects the Bangla table.
const String kLangEnglish = 'en';
const String kLangBangla = 'bn';

/// [english] in [language]. Keys missing from the Bangla table, and every
/// key in English, come back unchanged. Pure Dart, so PDF code can use it.
String translateFor(String english, String language) {
  if (language != kLangBangla) {
    return english;
  }
  return kBanglaStrings[english] ?? english;
}

/// Writes [value] with Bengali digits, for Bangla PDF and UI text.
String bengaliDigits(int value) {
  const String western = '0123456789';
  const String bengali = '০১২৩৪৫৬৭৮৯';
  final StringBuffer out = StringBuffer();
  for (final String c in value.toString().split('')) {
    final int i = western.indexOf(c);
    out.write(i < 0 ? c : bengali[i]);
  }
  return out.toString();
}
