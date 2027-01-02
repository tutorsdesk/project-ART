import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/paper/ssc_2027_pattern.dart';

SscSubjectPattern _subject(String name) {
  final SscSubjectPattern? p = sscPatternFor(name);
  if (p == null) {
    throw StateError('missing pattern for $name');
  }
  return p;
}

PatternSection _section(SscSubjectPattern p, SscSectionKind kind) {
  return p.sections.firstWhere((PatternSection s) => s.kind == kind);
}

void main() {
  test('every subject sums to its official marks', () {
    for (final SscSubjectPattern p in kSscSubjectPatterns) {
      expect(
        p.sectionMarks,
        p.theoryMarks,
        reason: '${p.name} sections must total the theory marks',
      );
    }
  });

  test('100-mark subjects and 75+25 subjects total correctly', () {
    for (final String name in <String>[
      'General Math',
      'Science',
      'BGS',
      'Religion',
      'Arts',
      'Commerce',
      'Bangla 1st',
      'Bangla 2nd',
      'English 1st',
      'English 2nd',
    ]) {
      expect(_subject(name).totalMarks, 100, reason: name);
    }
    for (final String name in <String>[
      'Physics',
      'Chemistry',
      'Biology',
      'Higher Math',
    ]) {
      final SscSubjectPattern p = _subject(name);
      expect(p.theoryMarks, 75, reason: name);
      expect(p.practicalMarks, 25, reason: name);
      expect(p.totalMarks, 100, reason: name);
    }
    final SscSubjectPattern ict = _subject('ICT');
    expect(ict.theoryMarks, 25);
    expect(ict.practicalMarks, 25);
  });

  test('Physics / Chemistry / Biology: 25 MCQ, 7 CQ, 7 Short', () {
    for (final String name in <String>['Physics', 'Chemistry', 'Biology']) {
      final SscSubjectPattern p = _subject(name);
      expect(p.mcqCount, 25, reason: name);
      expect(_section(p, SscSectionKind.mcq).marks, 25, reason: name);
      final PatternSection cq = _section(p, SscSectionKind.cq);
      expect(cq.itemCount, 7, reason: name);
      expect(cq.answerCount, 4, reason: name);
      expect(cq.marks, 40, reason: name);
      final PatternSection short = _section(p, SscSectionKind.short);
      expect(short.itemCount, 7, reason: name);
      expect(short.answerCount, 5, reason: name);
      expect(short.marks, 10, reason: name);
    }
  });

  test('General Math: MCQ groups fit 30, CQ 50, Short 20', () {
    final SscSubjectPattern p = _subject('General Math');
    expect(p.mcqCount, 30);
    expect(p.cqCount, 8);
    expect(p.shortCount, 15);
    final PatternSection mcq = _section(p, SscSectionKind.mcq);
    expect(mcq.groups.map((PatternGroup g) => g.minItems).toList(),
        <int>[12, 10, 5]);
    expect(mcq.groups.map((PatternGroup g) => g.maxItems).toList(),
        <int>[15, 13, 5]);
    expect(_section(p, SscSectionKind.cq).marks, 50);
    expect(_section(p, SscSectionKind.cq).groups.length, 4);
    expect(_section(p, SscSectionKind.short).answerCount, 10);
    expect(_section(p, SscSectionKind.short).marks, 20);
  });

  test('Higher Math: 25 MCQ, 7 CQ (40), 7 Short (10)', () {
    final SscSubjectPattern p = _subject('Higher Math');
    expect(p.mcqCount, 25);
    expect(p.cqCount, 7);
    expect(p.shortCount, 7);
    expect(_section(p, SscSectionKind.cq).marks, 40);
    expect(_section(p, SscSectionKind.cq).answerCount, 4);
    expect(_section(p, SscSectionKind.short).marks, 10);
  });

  test('Science group: 30 MCQ, 8 CQ (50), 15 Short (20)', () {
    for (final String name in <String>[
      'Science',
      'BGS',
      'Religion',
      'Arts',
      'Commerce',
    ]) {
      final SscSubjectPattern p = _subject(name);
      expect(p.mcqCount, 30, reason: name);
      expect(p.cqCount, 8, reason: name);
      expect(p.shortCount, 15, reason: name);
      expect(_section(p, SscSectionKind.cq).marks, 50, reason: name);
      expect(_section(p, SscSectionKind.short).marks, 20, reason: name);
    }
  });

  test('ICT: 15 MCQ (covers 15Q OMR) + 8 Short (5 = 10)', () {
    final SscSubjectPattern p = _subject('ICT');
    expect(p.mcqCount, 15);
    expect(p.shortCount, 8);
    expect(_section(p, SscSectionKind.short).answerCount, 5);
    expect(_section(p, SscSectionKind.short).marks, 10);
    expect(p.durationMinutes, 40);
  });

  test('Bangla 1st: prose/poetry splits and Sahapath rules', () {
    final SscSubjectPattern p = _subject('Bangla 1st');
    expect(p.mcqCount, 30);
    final PatternSection cq = _section(p, SscSectionKind.cq);
    expect(cq.itemCount, 8);
    expect(cq.answerCount, 5);
    expect(cq.marks, 50);
    expect(cq.groups.every((PatternGroup g) => g.minAnswer == 2), isTrue);
    final PatternSection sahapath = _section(p, SscSectionKind.sahapath);
    expect(sahapath.itemCount, 4);
    expect(sahapath.answerCount, 2);
    expect(sahapath.marks, 20);
    expect(sahapath.groups.every((PatternGroup g) => g.minAnswer == 1), isTrue);
  });

  test('Bangla 2nd: 30 MCQ + 70 written', () {
    final SscSubjectPattern p = _subject('Bangla 2nd');
    expect(p.mcqCount, 30);
    expect(
      p.sections
          .where((PatternSection s) => s.kind == SscSectionKind.written)
          .single
          .marks,
      70,
    );
  });

  test('English 1st: Reading 70 and Writing 30', () {
    final SscSubjectPattern p = _subject('English 1st');
    final int reading = p.sections
        .where((PatternSection s) => s.label.startsWith('Seen') ||
            s.label.startsWith('Poem') ||
            s.label.startsWith('Stories'))
        .fold(0, (int a, PatternSection s) => a + s.marks);
    final int writing = p.sections
        .where((PatternSection s) => s.label.startsWith('Completing') ||
            s.label == 'Dialogue')
        .fold(0, (int a, PatternSection s) => a + s.marks);
    expect(reading, 70);
    expect(writing, 30);
  });

  test('English 2nd: Grammar 60 and Writing 40 (10 + 10 + 20)', () {
    final SscSubjectPattern p = _subject('English 2nd');
    expect(p.sections.first.marks, 60);
    final int writing =
        p.sections.skip(1).fold(0, (int a, PatternSection s) => a + s.marks);
    expect(writing, 40);
  });

  test('every group split can form its listed item count', () {
    for (final SscSubjectPattern p in kSscSubjectPatterns) {
      for (final PatternSection s in p.sections) {
        expect(groupsMatchItems(s), isTrue, reason: '${p.name} / ${s.label}');
      }
    }
  });

  test('sscPatternFor returns null for an unknown subject', () {
    expect(sscPatternFor('Geography'), isNull);
  });
}
