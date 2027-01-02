import 'ssc_2027_pattern.dart';

/// Editable paper model: header fields plus an ordered list of questions.
/// Pure Dart. Corrupt stored rows are dropped field by field, never thrown.

/// Question kinds in the SSC 2027 pattern.
enum QuestionKind {
  mcq('MCQ'),
  cq('CQ'),
  short('Short');

  const QuestionKind(this.label);

  final String label;
}

const int kDefaultOptionCount = 4;
const int kMaxOptions = 6;
const int kMaxMarks = 100;

/// Largest MCQ count one printed OMR sheet can carry.
const int kMaxOmrMcq = 100;
const int kMinFontSize = 10;
const int kMaxFontSize = 14;
const int kDefaultFontSize = 11;
const int kMinYear = 2000;
const int kMaxYear = 2100;

int _idSequence = 0;

String _nextId() {
  _idSequence += 1;
  return '${DateTime.now().microsecondsSinceEpoch}$_idSequence';
}

/// A fresh id for a paper. Unique within one device session.
String newPaperId() => _nextId();

/// A fresh id for a question.
String newQuestionId() => _nextId();

QuestionKind? _kindNamed(Object? value) {
  for (final QuestionKind kind in QuestionKind.values) {
    if (kind.name == value) {
      return kind;
    }
  }
  return null;
}

/// One question. MCQs carry their option texts; CQ and Short do not.
final class PaperQuestion {
  const PaperQuestion({
    required this.id,
    required this.kind,
    this.text = '',
    this.marks = 1,
    this.options = const <String>[],
  });

  final String id;
  final QuestionKind kind;
  final String text;
  final int marks;
  final List<String> options;

  bool get isBlank => text.trim().isEmpty;

  PaperQuestion copyWith({String? text, int? marks, List<String>? options}) {
    return PaperQuestion(
      id: id,
      kind: kind,
      text: text ?? this.text,
      marks: marks ?? this.marks,
      options: options ?? this.options,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'kind': kind.name,
      'text': text,
      'marks': marks,
      'options': options,
    };
  }

  /// Returns null when the row is unusable. Options beyond the cap are cut.
  static PaperQuestion? tryFromMap(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return null;
    }
    final Object? id = raw['id'];
    final QuestionKind? kind = _kindNamed(raw['kind']);
    final Object? text = raw['text'];
    final Object? marks = raw['marks'];
    if (id is! String || id.isEmpty || kind == null) {
      return null;
    }
    if (text is! String || marks is! int) {
      return null;
    }
    if (marks < 0 || marks > kMaxMarks) {
      return null;
    }
    final Object? rawOptions = raw['options'];
    final List<String> options = <String>[];
    if (rawOptions is List<Object?>) {
      for (final Object? o in rawOptions) {
        if (o is String && options.length < kMaxOptions) {
          options.add(o);
        }
      }
    }
    return PaperQuestion(
      id: id,
      kind: kind,
      text: text,
      marks: marks,
      options: options,
    );
  }
}

/// A whole paper: header fields, display settings, and questions in order.
final class PaperDocument {
  const PaperDocument({
    required this.id,
    required this.title,
    required this.subject,
    required this.year,
    required this.timeLimitMinutes,
    this.includeOmr = false,
    this.fontSize = kDefaultFontSize,
    this.optionsInRow = false,
    this.questions = const <PaperQuestion>[],
  });

  final String id;
  final String title;
  final String subject;
  final String year;
  final int timeLimitMinutes;
  final bool includeOmr;
  final int fontSize;
  final bool optionsInRow;
  final List<PaperQuestion> questions;

  int get totalMarks {
    int sum = 0;
    for (final PaperQuestion q in questions) {
      sum += q.marks;
    }
    return sum;
  }

  int countOf(QuestionKind kind) {
    int n = 0;
    for (final PaperQuestion q in questions) {
      if (q.kind == kind) {
        n += 1;
      }
    }
    return n;
  }

  int get mcqCount => countOf(QuestionKind.mcq);

  PaperDocument copyWith({
    String? title,
    String? subject,
    String? year,
    int? timeLimitMinutes,
    bool? includeOmr,
    int? fontSize,
    bool? optionsInRow,
    List<PaperQuestion>? questions,
  }) {
    return PaperDocument(
      id: id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      year: year ?? this.year,
      timeLimitMinutes: timeLimitMinutes ?? this.timeLimitMinutes,
      includeOmr: includeOmr ?? this.includeOmr,
      fontSize: fontSize ?? this.fontSize,
      optionsInRow: optionsInRow ?? this.optionsInRow,
      questions: questions ?? this.questions,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'subject': subject,
      'year': year,
      'timeLimitMinutes': timeLimitMinutes,
      'includeOmr': includeOmr,
      'fontSize': fontSize,
      'optionsInRow': optionsInRow,
      'questions': <Map<String, Object?>>[
        for (final PaperQuestion q in questions) q.toMap(),
      ],
    };
  }

  /// Returns null only when the header is unusable. Bad questions are dropped.
  static PaperDocument? tryFromMap(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return null;
    }
    final Object? id = raw['id'];
    final Object? title = raw['title'];
    final Object? subject = raw['subject'];
    final Object? year = raw['year'];
    final Object? time = raw['timeLimitMinutes'];
    if (id is! String || id.isEmpty || title is! String) {
      return null;
    }
    if (subject is! String || year is! String || time is! int) {
      return null;
    }
    final Object? size = raw['fontSize'];
    final Object? rawQuestions = raw['questions'];
    final List<PaperQuestion> questions = <PaperQuestion>[];
    if (rawQuestions is List<Object?>) {
      for (final Object? row in rawQuestions) {
        final PaperQuestion? q = PaperQuestion.tryFromMap(row);
        if (q != null) {
          questions.add(q);
        }
      }
    }
    return PaperDocument(
      id: id,
      title: title,
      subject: subject,
      year: year,
      timeLimitMinutes: time < 0 ? 0 : time,
      includeOmr: raw['includeOmr'] == true,
      fontSize: size is int ? clampFontSize(size) : kDefaultFontSize,
      optionsInRow: raw['optionsInRow'] == true,
      questions: questions,
    );
  }
}

int clampFontSize(int size) {
  if (size < kMinFontSize) {
    return kMinFontSize;
  }
  if (size > kMaxFontSize) {
    return kMaxFontSize;
  }
  return size;
}

/// Error text for a year field, or null when the year is usable.
String? paperYearError(String raw) {
  final String year = raw.trim();
  if (!RegExp(r'^\d{4}$').hasMatch(year)) {
    return 'Enter a 4-digit year.';
  }
  final int n = int.parse(year);
  if (n < kMinYear || n > kMaxYear) {
    return 'Year must be between $kMinYear and $kMaxYear.';
  }
  return null;
}

/// "3 hours", "1 hour 30 minutes", "40 minutes".
String timeLimitLabel(int minutes) {
  if (minutes <= 0) {
    return 'No time limit';
  }
  final int hours = minutes ~/ 60;
  final int rest = minutes % 60;
  if (hours == 0) {
    return '$minutes minutes';
  }
  final String h = hours == 1 ? '1 hour' : '$hours hours';
  if (rest == 0) {
    return h;
  }
  return '$h $rest minutes';
}

SscSectionKind _sectionKindOf(QuestionKind kind) {
  switch (kind) {
    case QuestionKind.mcq:
      return SscSectionKind.mcq;
    case QuestionKind.cq:
      return SscSectionKind.cq;
    case QuestionKind.short:
      return SscSectionKind.short;
  }
}

/// Default marks for a new question: the pattern section's marks split
/// evenly across its items when that divides cleanly, otherwise 1.
int defaultMarksFor(String subject, QuestionKind kind) {
  final SscSubjectPattern? pattern = sscPatternFor(subject);
  if (pattern == null) {
    return 1;
  }
  for (final PatternSection s in pattern.sections) {
    final int items = s.itemCount ?? 0;
    if (s.kind == _sectionKindOf(kind) && items > 0 && s.marks % items == 0) {
      return s.marks ~/ items;
    }
  }
  return 1;
}

/// A new question with empty text. MCQs get blank option slots.
PaperQuestion newQuestion(QuestionKind kind, {required int marks}) {
  return PaperQuestion(
    id: newQuestionId(),
    kind: kind,
    marks: marks,
    options: kind == QuestionKind.mcq
        ? List<String>.generate(kDefaultOptionCount, (int _) => '')
        : const <String>[],
  );
}

/// A paper with blank questions for each count. Used by New Paper.
PaperDocument paperFromCounts({
  required String id,
  required String title,
  required String subject,
  required String year,
  required int timeLimitMinutes,
  required int mcq,
  required int cq,
  required int short,
  bool includeOmr = false,
}) {
  final List<PaperQuestion> questions = <PaperQuestion>[];
  void addKind(QuestionKind kind, int n) {
    final int marks = defaultMarksFor(subject, kind);
    for (int i = 0; i < n; i++) {
      questions.add(newQuestion(kind, marks: marks));
    }
  }

  addKind(QuestionKind.mcq, mcq);
  addKind(QuestionKind.cq, cq);
  addKind(QuestionKind.short, short);
  return PaperDocument(
    id: id,
    title: title,
    subject: subject,
    year: year,
    timeLimitMinutes: timeLimitMinutes,
    includeOmr: includeOmr,
    questions: questions,
  );
}

/// Heading shown above each question section, in paper and PDF.
String sectionTitleOf(QuestionKind kind) {
  switch (kind) {
    case QuestionKind.mcq:
      return 'Multiple Choice';
    case QuestionKind.cq:
      return 'Creative Questions';
    case QuestionKind.short:
      return 'Short Questions';
  }
}

/// "A", "B", ... for option slot [index].
String optionLetter(int index) => String.fromCharCode(65 + index);
