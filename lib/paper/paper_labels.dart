import '../core/translate.dart';
import 'paper_document.dart';

/// Time-limit text in [language]. English uses [timeLimitLabel]; Bangla
/// writes the hours and minutes in Bengali digits and words.
String localizedTimeLimit(int minutes, String language) {
  if (language != kLangBangla) {
    return timeLimitLabel(minutes);
  }
  if (minutes <= 0) {
    return translateFor('No time limit', language);
  }
  final int hours = minutes ~/ 60;
  final int rest = minutes % 60;
  final String hourWord = translateFor('Hours', language);
  final String minuteWord = translateFor('Minutes', language);
  if (hours == 0) {
    return '${bengaliDigits(minutes)} $minuteWord';
  }
  final String hourText = '${bengaliDigits(hours)} $hourWord';
  if (rest == 0) {
    return hourText;
  }
  return '$hourText ${bengaliDigits(rest)} $minuteWord';
}
