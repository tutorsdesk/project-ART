import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/paper/paper_document.dart';

PaperDocument _sample() {
  return const PaperDocument(
    id: 'p1',
    title: 'Physics Term',
    subject: 'Physics',
    year: '2027',
    timeLimitMinutes: 180,
    includeOmr: true,
    fontSize: 12,
    optionsInRow: true,
    questions: <PaperQuestion>[
      PaperQuestion(
        id: 'q1',
        kind: QuestionKind.mcq,
        text: 'Unit of force?',
        marks: 1,
        options: <String>['N', 'J', 'W', 'Pa'],
      ),
      PaperQuestion(
        id: 'q2',
        kind: QuestionKind.cq,
        text: 'Explain.',
        marks: 10,
      ),
    ],
  );
}

void main() {
  test('a document round-trips through its map form', () {
    final PaperDocument doc = _sample();
    final PaperDocument? back = PaperDocument.tryFromMap(doc.toMap());
    expect(back, isNotNull);
    expect(back!.title, 'Physics Term');
    expect(back.year, '2027');
    expect(back.includeOmr, isTrue);
    expect(back.optionsInRow, isTrue);
    expect(back.fontSize, 12);
    expect(back.questions.map((PaperQuestion q) => q.id), <String>['q1', 'q2']);
    expect(back.questions.first.options, <String>['N', 'J', 'W', 'Pa']);
    expect(back.totalMarks, 11);
  });

  test('corrupt question rows are dropped and valid ones kept', () {
    final Map<String, Object?> raw = _sample().toMap();
    raw['questions'] = <Object?>[
      'not a map',
      <String, Object?>{'id': 'x', 'kind': 'essay', 'text': '', 'marks': 1},
      <String, Object?>{'id': 'y', 'kind': 'cq', 'text': 5, 'marks': 1},
      <String, Object?>{'id': 'z', 'kind': 'short', 'text': 'ok', 'marks': 2},
    ];
    final PaperDocument? doc = PaperDocument.tryFromMap(raw);
    expect(doc, isNotNull);
    expect(doc!.questions.map((PaperQuestion q) => q.id), <String>['z']);
  });

  test('a header missing required fields is rejected', () {
    final Map<String, Object?> raw = _sample().toMap()..remove('title');
    expect(PaperDocument.tryFromMap(raw), isNull);
    expect(PaperDocument.tryFromMap('nope'), isNull);
  });

  test('font size is clamped and options are capped', () {
    final Map<String, Object?> raw = _sample().toMap()..['fontSize'] = 99;
    expect(PaperDocument.tryFromMap(raw)!.fontSize, kMaxFontSize);
    expect(clampFontSize(1), kMinFontSize);
    final PaperQuestion? q = PaperQuestion.tryFromMap(<String, Object?>{
      'id': 'q',
      'kind': 'mcq',
      'text': 't',
      'marks': 1,
      'options': <Object?>['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'],
    });
    expect(q!.options.length, kMaxOptions);
  });

  test('year validation accepts 4-digit years in range only', () {
    expect(paperYearError('2027'), isNull);
    expect(paperYearError(' 2000 '), isNull);
    expect(paperYearError(''), isNotNull);
    expect(paperYearError('27'), isNotNull);
    expect(paperYearError('20x7'), isNotNull);
    expect(paperYearError('1999'), isNotNull);
    expect(paperYearError('2101'), isNotNull);
  });

  test('time limit labels read naturally', () {
    expect(timeLimitLabel(180), '3 hours');
    expect(timeLimitLabel(90), '1 hour 30 minutes');
    expect(timeLimitLabel(40), '40 minutes');
    expect(timeLimitLabel(0), 'No time limit');
  });

  test('paperFromCounts builds blank questions in section order', () {
    final PaperDocument doc = paperFromCounts(
      id: 'p',
      title: 'T',
      subject: 'Physics',
      year: '2027',
      timeLimitMinutes: 180,
      mcq: 25,
      cq: 7,
      short: 7,
    );
    expect(doc.questions.length, 39);
    expect(doc.mcqCount, 25);
    expect(doc.countOf(QuestionKind.cq), 7);
    expect(doc.countOf(QuestionKind.short), 7);
    expect(doc.questions.first.kind, QuestionKind.mcq);
    expect(doc.questions.first.options.length, kDefaultOptionCount);
    expect(doc.questions.every((PaperQuestion q) => q.isBlank), isTrue);
  });

  test('an unknown subject falls back to one mark per question', () {
    expect(defaultMarksFor('Not a subject', QuestionKind.mcq), 1);
  });
}
