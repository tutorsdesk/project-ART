import '../data/local_records.dart';
import 'paper_document.dart';

/// Pure edits on [PaperDocument]. Each returns a new document and leaves the
/// input untouched, so the editor can store every result as an undo step.

/// Appends a blank question of [kind] and returns the new document.
PaperDocument addQuestion(PaperDocument doc, QuestionKind kind) {
  final PaperQuestion q = newQuestion(
    kind,
    marks: defaultMarksFor(doc.subject, kind),
  );
  return doc.copyWith(questions: <PaperQuestion>[...doc.questions, q]);
}

/// Replaces the question that shares [next]'s id. Unknown ids change nothing.
PaperDocument updateQuestion(PaperDocument doc, PaperQuestion next) {
  final List<PaperQuestion> out = <PaperQuestion>[
    for (final PaperQuestion q in doc.questions) q.id == next.id ? next : q,
  ];
  return doc.copyWith(questions: out);
}

/// Drops the question with [id]. Unknown ids change nothing.
PaperDocument removeQuestion(PaperDocument doc, String id) {
  return doc.copyWith(
    questions: <PaperQuestion>[
      for (final PaperQuestion q in doc.questions)
        if (q.id != id) q,
    ],
  );
}

/// Moves the question at [from] so it ends up at index [to] in the result.
/// Out-of-range indexes change nothing.
PaperDocument moveQuestion(PaperDocument doc, int from, int to) {
  final int n = doc.questions.length;
  if (from < 0 || from >= n || to < 0 || to >= n || from == to) {
    return doc;
  }
  final List<PaperQuestion> out = List<PaperQuestion>.of(doc.questions);
  final PaperQuestion moved = out.removeAt(from);
  out.insert(to, moved);
  return doc.copyWith(questions: out);
}

/// Index-row summary for [doc]. Chapter fields come from the existing row.
PaperSummary summaryOf(
  PaperDocument doc, {
  required PaperStatus status,
  List<String> chapters = const <String>[],
  bool allChapters = false,
}) {
  return PaperSummary(
    id: doc.id,
    title: doc.title,
    status: status,
    questionCount: doc.questions.length,
    subject: doc.subject,
    mcqCount: doc.countOf(QuestionKind.mcq),
    cqCount: doc.countOf(QuestionKind.cq),
    shortCount: doc.countOf(QuestionKind.short),
    durationMinutes: doc.timeLimitMinutes,
    chapters: chapters,
    allChapters: allChapters,
    includeOmr: doc.includeOmr,
  );
}

/// Copy of [doc] under a new id and title, with fresh question ids.
PaperDocument duplicateDocument(
  PaperDocument doc, {
  required String id,
  required String title,
}) {
  return PaperDocument(
    id: id,
    title: title,
    subject: doc.subject,
    year: doc.year,
    timeLimitMinutes: doc.timeLimitMinutes,
    includeOmr: doc.includeOmr,
    fontSize: doc.fontSize,
    optionsInRow: doc.optionsInRow,
    questions: <PaperQuestion>[
      for (final PaperQuestion q in doc.questions)
        PaperQuestion(
          id: newQuestionId(),
          kind: q.kind,
          text: q.text,
          marks: q.marks,
          options: q.options,
        ),
    ],
  );
}
