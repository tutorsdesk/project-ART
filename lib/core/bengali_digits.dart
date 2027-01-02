/// Normalizes Bengali digits (০–৯) to ASCII 0–9 and strips leading zeros
/// so scanned rolls match saved rosters. Pure Dart, Windows-safe.
String normalizeRoll(String input) {
  const String bengali = '০১২৩৪৫৬৭৮৯';
  final StringBuffer out = StringBuffer();
  for (final int rune in input.runes) {
    final String ch = String.fromCharCode(rune);
    final int idx = bengali.indexOf(ch);
    out.write(idx >= 0 ? idx.toString() : ch);
  }
  final String ascii = out.toString().trim();
  final String stripped = ascii.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  return stripped;
}

/// Converts Bengali digits (০–৯) to ASCII 0–9 anywhere in [input].
/// Other characters, including Bengali letters, are left unchanged.
String bengaliDigitsToAscii(String input) {
  const String bengali = '০১২৩৪৫৬৭৮৯';
  final StringBuffer out = StringBuffer();
  for (final int rune in input.runes) {
    final String ch = String.fromCharCode(rune);
    final int idx = bengali.indexOf(ch);
    out.write(idx >= 0 ? idx.toString() : ch);
  }
  return out.toString();
}
