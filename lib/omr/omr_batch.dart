import '../core/bengali_digits.dart';
import 'omr_scanner.dart';

/// Question counts a sitting can use. They match the printed sheet layouts.
const List<int> kBatchQuestionCounts = <int>[15, 25, 30, 50, 100];

final RegExp _rollPattern = RegExp(r'^[0-9?]{0,10}$');
final RegExp _answerPattern = RegExp(r'^[A-D?-]+$');
final RegExp _setPattern = RegExp(r'^[A-D?]?$');
final RegExp _keyPattern = RegExp(r'^[A-D]*$');

/// One graded sheet. [roll] holds digits, with '?' where unclear. [answers]
/// has one character per question: 'A'..'D', '-' blank, '?' unclear.
final class ScannedSheet {
  const ScannedSheet({
    required this.id,
    required this.roll,
    required this.answers,
    required this.setLetter,
    this.reviewed = false,
  });

  final String id;
  final String roll;
  final String answers;
  final String setLetter;

  /// True once a teacher has opened and saved this sheet in Sheet Review.
  final bool reviewed;

  /// Unclear marks left on this sheet across roll, answers and set.
  int get unclearCount =>
      _countUnclear(roll) + _countUnclear(answers) + _countUnclear(setLetter);

  bool get needsReview => unclearCount > 0;

  ScannedSheet copyWith({
    String? roll,
    String? answers,
    String? setLetter,
    bool? reviewed,
  }) {
    return ScannedSheet(
      id: id,
      roll: roll ?? this.roll,
      answers: answers ?? this.answers,
      setLetter: setLetter ?? this.setLetter,
      reviewed: reviewed ?? this.reviewed,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'roll': roll,
      'answers': answers,
      'setLetter': setLetter,
      'reviewed': reviewed,
    };
  }

  /// Returns null for a corrupt row, so one bad sheet never drops the batch.
  static ScannedSheet? tryFromMap(Object? raw, {required int questionCount}) {
    if (raw is! Map<String, Object?>) {
      return null;
    }
    final Object? id = raw['id'];
    final Object? roll = raw['roll'];
    final Object? answers = raw['answers'];
    final Object? setLetter = raw['setLetter'];
    if (id is! String || id.isEmpty) {
      return null;
    }
    if (roll is! String || !_rollPattern.hasMatch(roll)) {
      return null;
    }
    if (answers is! String ||
        answers.length != questionCount ||
        !_answerPattern.hasMatch(answers)) {
      return null;
    }
    if (setLetter is! String || !_setPattern.hasMatch(setLetter)) {
      return null;
    }
    return ScannedSheet(
      id: id,
      roll: roll,
      answers: answers,
      setLetter: setLetter,
      reviewed: raw['reviewed'] == true,
    );
  }

  static int _countUnclear(String text) {
    int count = 0;
    for (final int unit in text.codeUnits) {
      if (unit == 0x3F) {
        count++;
      }
    }
    return count;
  }
}

/// One sitting: an exam title, its question count, the answer key, an optional
/// linked roster, and the sheets scanned so far.
final class OmBatchSession {
  const OmBatchSession({
    required this.id,
    required this.title,
    required this.questionCount,
    required this.answerKey,
    this.rosterId = '',
    this.rosterName = '',
    this.sheets = const <ScannedSheet>[],
  });

  final String id;
  final String title;
  final int questionCount;

  /// One letter per question. Empty until a key is entered.
  final String answerKey;
  final String rosterId;
  final String rosterName;
  final List<ScannedSheet> sheets;

  bool get hasFullKey => answerKey.length == questionCount;

  int get scanned => sheets.length;

  List<ScannedSheet> get unclearSheets {
    return <ScannedSheet>[
      for (final ScannedSheet s in sheets)
        if (s.needsReview) s,
    ];
  }

  int get unclearSheetCount => unclearSheets.length;

  ScannedSheet? sheetById(String id) {
    for (final ScannedSheet s in sheets) {
      if (s.id == id) {
        return s;
      }
    }
    return null;
  }

  OmBatchSession copyWith({
    String? title,
    int? questionCount,
    String? answerKey,
    String? rosterId,
    String? rosterName,
    List<ScannedSheet>? sheets,
  }) {
    return OmBatchSession(
      id: id,
      title: title ?? this.title,
      questionCount: questionCount ?? this.questionCount,
      answerKey: answerKey ?? this.answerKey,
      rosterId: rosterId ?? this.rosterId,
      rosterName: rosterName ?? this.rosterName,
      sheets: sheets ?? this.sheets,
    );
  }

  OmBatchSession withSheet(ScannedSheet sheet) {
    return copyWith(sheets: <ScannedSheet>[...sheets, sheet]);
  }

  /// Replaces the sheet with the same id. Appends it when the id is new.
  OmBatchSession replacingSheet(ScannedSheet sheet) {
    final List<ScannedSheet> next = <ScannedSheet>[];
    bool replaced = false;
    for (final ScannedSheet s in sheets) {
      if (s.id == sheet.id) {
        next.add(sheet);
        replaced = true;
      } else {
        next.add(s);
      }
    }
    if (!replaced) {
      next.add(sheet);
    }
    return copyWith(sheets: next);
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'questionCount': questionCount,
      'answerKey': answerKey,
      'rosterId': rosterId,
      'rosterName': rosterName,
      'sheets': <Map<String, Object?>>[
        for (final ScannedSheet s in sheets) s.toMap(),
      ],
    };
  }

  /// Returns null when the header is corrupt. Bad sheet rows are skipped.
  static OmBatchSession? tryFromMap(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return null;
    }
    final Object? id = raw['id'];
    final Object? title = raw['title'];
    final Object? count = raw['questionCount'];
    final Object? key = raw['answerKey'];
    final Object? rows = raw['sheets'];
    if (id is! String || id.isEmpty || title is! String) {
      return null;
    }
    if (count is! int || !kBatchQuestionCounts.contains(count)) {
      return null;
    }
    if (key is! String || key.length > count || !_keyPattern.hasMatch(key)) {
      return null;
    }
    if (rows is! List<Object?>) {
      return null;
    }
    final List<ScannedSheet> sheets = <ScannedSheet>[];
    for (final Object? row in rows) {
      final ScannedSheet? sheet =
          ScannedSheet.tryFromMap(row, questionCount: count);
      if (sheet != null) {
        sheets.add(sheet);
      }
    }
    final Object? rosterId = raw['rosterId'];
    final Object? rosterName = raw['rosterName'];
    return OmBatchSession(
      id: id,
      title: title,
      questionCount: count,
      answerKey: key,
      rosterId: rosterId is String ? rosterId : '',
      rosterName: rosterName is String ? rosterName : '',
      sheets: sheets,
    );
  }
}

/// A fresh id for sittings and sheets. Microsecond time is unique enough for
/// one device.
String newBatchId() => DateTime.now().microsecondsSinceEpoch.toString();

/// Uppercases and removes spaces from a typed key.
String normalizeAnswerKey(String raw) {
  return raw.toUpperCase().replaceAll(RegExp(r'\s+'), '');
}

/// Returns an error message when [raw] is not a full key for [count].
String? validateAnswerKey(String raw, int count) {
  final String key = normalizeAnswerKey(raw);
  if (key.length != count) {
    return 'Enter all $count answers, using A, B, C or D.';
  }
  if (!_keyPattern.hasMatch(key)) {
    return 'Use only A, B, C or D.';
  }
  return null;
}

/// Builds a sheet from a successful engine scan. Returns null otherwise.
ScannedSheet? sheetFromScan(OmrSheetResult result, String id) {
  if (result.status != OmrScanStatus.ok) {
    return null;
  }
  return ScannedSheet(
    id: id,
    roll: result.roll,
    answers: result.answers,
    setLetter: result.setLetter,
  );
}

/// Number of questions whose answer matches the key.
int correctCount(String answers, String key) {
  final int n = answers.length < key.length ? answers.length : key.length;
  int correct = 0;
  for (int i = 0; i < n; i++) {
    if (answers[i] == key[i]) {
      correct++;
    }
  }
  return correct;
}

/// Percent score for a sheet, or null when there is no key.
int? percentScore(ScannedSheet sheet, String key) {
  if (key.isEmpty) {
    return null;
  }
  return (correctCount(sheet.answers, key) * 100 / key.length).round();
}

/// The roll to match against a roster. Empty when any digit is unclear.
String rollMatchKey(String roll) {
  if (roll.isEmpty || roll.contains('?')) {
    return '';
  }
  return normalizeRoll(roll);
}
