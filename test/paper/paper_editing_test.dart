import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/data/local_records.dart';
import 'package:pathdan/paper/paper_document.dart';
import 'package:pathdan/paper/paper_editing.dart';

PaperDocument _doc() {
  return const PaperDocument(
    id: 'p',
    title: 'Term',
    subject: 'Physics',
    year: '2027',
    timeLimitMinutes: 60,
    questions: <PaperQuestion>[
      PaperQuestion(id: 'a', kind: QuestionKind.mcq, text: 'A?'),
      PaperQuestion(id: 'b', kind: QuestionKind.cq, text: 'B?', marks: 10),
      PaperQuestion(id: 'c', kind: QuestionKind.short, text: 'C?', marks: 2),
    ],
  );
}

List<String> _ids(PaperDocument doc) {
  return doc.questions.map((PaperQuestion q) => q.id).toList();
}

void main() {
  test('addQuestion appends a blank question with pattern marks', () {
    final PaperDocument next = addQuestion(_doc(), QuestionKind.mcq);
    expect(next.questions.length, 4);
    final PaperQuestion added = next.questions.last;
    expect(added.kind, QuestionKind.mcq);
    expect(added.isBlank, isTrue);
    expect(added.options.length, kDefaultOptionCount);
    expect(added.marks, defaultMarksFor('Physics', QuestionKind.mcq));
  });

  test('updateQuestion replaces only the matching question', () {
    final PaperDocument base = _doc();
    final PaperDocument next = updateQuestion(
      base,
      base.questions[1].copyWith(text: 'Explain force.', marks: 5),
    );
    expect(next.questions[1].text, 'Explain force.');
    expect(next.questions[1].marks, 5);
    expect(next.questions[0].text, 'A?');
    // The input document is never changed.
    expect(base.questions[1].text, 'B?');
  });

  test('updateQuestion with an unknown id changes nothing', () {
    final PaperDocument base = _doc();
    final PaperDocument next = updateQuestion(
      base,
      const PaperQuestion(id: 'zz', kind: QuestionKind.cq, text: 'x'),
    );
    expect(_ids(next), _ids(base));
    expect(next.questions.map((PaperQuestion q) => q.text), <String>[
      'A?',
      'B?',
      'C?',
    ]);
  });

  test('removeQuestion drops one question by id', () {
    final PaperDocument next = removeQuestion(_doc(), 'b');
    expect(_ids(next), <String>['a', 'c']);
    expect(_ids(removeQuestion(_doc(), 'nope')), <String>['a', 'b', 'c']);
  });

  test('moveQuestion reorders forward and backward', () {
    expect(_ids(moveQuestion(_doc(), 0, 2)), <String>['b', 'c', 'a']);
    expect(_ids(moveQuestion(_doc(), 2, 0)), <String>['c', 'a', 'b']);
  });

  test('moveQuestion ignores out-of-range and no-op moves', () {
    expect(_ids(moveQuestion(_doc(), 1, 1)), <String>['a', 'b', 'c']);
    expect(_ids(moveQuestion(_doc(), -1, 0)), <String>['a', 'b', 'c']);
    expect(_ids(moveQuestion(_doc(), 0, 9)), <String>['a', 'b', 'c']);
  });

  test('summaryOf counts questions by kind and keeps chapters', () {
    final PaperSummary s = summaryOf(
      _doc(),
      status: PaperStatus.draft,
      chapters: const <String>['Motion'],
    );
    expect(s.id, 'p');
    expect(s.questionCount, 3);
    expect(s.mcqCount, 1);
    expect(s.cqCount, 1);
    expect(s.shortCount, 1);
    expect(s.durationMinutes, 60);
    expect(s.chapters, <String>['Motion']);
  });

  test('duplicateDocument copies content under new ids', () {
    final PaperDocument copy = duplicateDocument(
      _doc(),
      id: 'copy',
      title: 'Term (copy)',
    );
    expect(copy.id, 'copy');
    expect(copy.title, 'Term (copy)');
    expect(copy.questions.map((PaperQuestion q) => q.text), <String>[
      'A?',
      'B?',
      'C?',
    ]);
    for (final PaperQuestion q in copy.questions) {
      expect(_ids(_doc()).contains(q.id), isFalse);
    }
  });
}
