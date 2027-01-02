/// Official SSC 2027 question-pattern tables. Pure Dart, no Flutter imports.
///
/// Every subject is expressed as sections. A section records how many items
/// the board lists, how many the student answers, and the marks it carries.
/// [marks] is stored explicitly (not derived) so the table reads like the
/// board's own pattern, and unit tests check each subject totals correctly.
enum SscSectionKind { mcq, cq, short, sahapath, written }

/// A sub-group inside a section, for example Arithmetic inside General Math
/// MCQs. [minAnswer] is the number of answers the student must give from
/// this group (used by CQ/Sahapath "at least one of each" rules).
final class PatternGroup {
  const PatternGroup({
    required this.label,
    required this.minItems,
    required this.maxItems,
    this.minAnswer = 0,
  });

  final String label;
  final int minItems;
  final int maxItems;
  final int minAnswer;
}

final class PatternSection {
  const PatternSection({
    required this.label,
    required this.kind,
    required this.marks,
    this.itemCount,
    this.answerCount,
    this.groups = const <PatternGroup>[],
    this.note,
  });

  final String label;
  final SscSectionKind kind;

  /// Total marks this section contributes to the paper.
  final int marks;

  /// Items listed in the section, when the pattern specifies a count.
  final int? itemCount;

  /// Items the student answers, when the pattern specifies it.
  final int? answerCount;
  final List<PatternGroup> groups;

  /// Short board note for sections whose split is not fully specified.
  final String? note;
}

final class SscSubjectPattern {
  const SscSubjectPattern({
    required this.name,
    required this.theoryMarks,
    required this.practicalMarks,
    required this.durationMinutes,
    required this.sections,
    this.note,
  });

  final String name;
  final int theoryMarks;
  final int practicalMarks;
  final int durationMinutes;
  final List<PatternSection> sections;
  final String? note;

  int get totalMarks => theoryMarks + practicalMarks;

  int get sectionMarks {
    int sum = 0;
    for (final PatternSection s in sections) {
      sum += s.marks;
    }
    return sum;
  }

  /// Listed items of one kind. Used to prefill the New Paper counts.
  int itemsOf(SscSectionKind kind) {
    int sum = 0;
    for (final PatternSection s in sections) {
      if (s.kind == kind) {
        sum += s.itemCount ?? 0;
      }
    }
    return sum;
  }

  int get mcqCount => itemsOf(SscSectionKind.mcq);
  int get cqCount => itemsOf(SscSectionKind.cq);
  int get shortCount => itemsOf(SscSectionKind.short);
}

/// Physics, Chemistry, and Biology share this table: 75 theory + 25 practical.
const List<PatternSection> _scienceTheory75 = <PatternSection>[
  PatternSection(
    label: 'MCQ',
    kind: SscSectionKind.mcq,
    itemCount: 25,
    answerCount: 25,
    marks: 25,
  ),
  PatternSection(
    label: 'CQ',
    kind: SscSectionKind.cq,
    itemCount: 7,
    answerCount: 4,
    marks: 40,
  ),
  PatternSection(
    label: 'Short',
    kind: SscSectionKind.short,
    itemCount: 7,
    answerCount: 5,
    marks: 10,
  ),
];

/// Science / BGS / Religion / Arts / Commerce: 100 marks, 3 hours.
const List<PatternSection> _generalSection100 = <PatternSection>[
  PatternSection(
    label: 'MCQ',
    kind: SscSectionKind.mcq,
    itemCount: 30,
    answerCount: 30,
    marks: 30,
  ),
  PatternSection(
    label: 'CQ',
    kind: SscSectionKind.cq,
    itemCount: 8,
    answerCount: 5,
    marks: 50,
  ),
  PatternSection(
    label: 'Short',
    kind: SscSectionKind.short,
    itemCount: 15,
    answerCount: 10,
    marks: 20,
  ),
];

const List<PatternSection> _generalMathSections = <PatternSection>[
  PatternSection(
    label: 'MCQ',
    kind: SscSectionKind.mcq,
    itemCount: 30,
    answerCount: 30,
    marks: 30,
    groups: <PatternGroup>[
      PatternGroup(label: 'Algebra', minItems: 12, maxItems: 15),
      PatternGroup(label: 'Geometry', minItems: 10, maxItems: 13),
      PatternGroup(
        label: 'Trigonometry & Mensuration',
        minItems: 5,
        maxItems: 5,
      ),
    ],
  ),
  PatternSection(
    label: 'CQ',
    kind: SscSectionKind.cq,
    itemCount: 8,
    answerCount: 5,
    marks: 50,
    groups: <PatternGroup>[
      PatternGroup(label: 'Algebra', minItems: 2, maxItems: 2, minAnswer: 1),
      PatternGroup(label: 'Geometry', minItems: 2, maxItems: 2, minAnswer: 1),
      PatternGroup(
        label: 'Trigonometry & Mensuration',
        minItems: 2,
        maxItems: 2,
        minAnswer: 1,
      ),
      PatternGroup(label: 'Statistics', minItems: 2, maxItems: 2, minAnswer: 1),
    ],
  ),
  PatternSection(
    label: 'Short',
    kind: SscSectionKind.short,
    itemCount: 15,
    answerCount: 10,
    marks: 20,
  ),
];

const List<PatternSection> _higherMathTheory75 = <PatternSection>[
  PatternSection(
    label: 'MCQ',
    kind: SscSectionKind.mcq,
    itemCount: 25,
    answerCount: 25,
    marks: 25,
    groups: <PatternGroup>[
      PatternGroup(label: 'Algebra', minItems: 8, maxItems: 12),
      PatternGroup(label: 'Geometry & Vector', minItems: 8, maxItems: 12),
      PatternGroup(
        label: 'Trigonometry & Probability',
        minItems: 5,
        maxItems: 5,
      ),
    ],
  ),
  PatternSection(
    label: 'CQ',
    kind: SscSectionKind.cq,
    itemCount: 7,
    answerCount: 4,
    marks: 40,
    groups: <PatternGroup>[
      PatternGroup(label: 'Algebra', minItems: 3, maxItems: 3, minAnswer: 1),
      PatternGroup(
        label: 'Geometry & Vector',
        minItems: 2,
        maxItems: 2,
        minAnswer: 1,
      ),
      PatternGroup(
        label: 'Trigonometry & Probability',
        minItems: 2,
        maxItems: 2,
        minAnswer: 1,
      ),
    ],
  ),
  PatternSection(
    label: 'Short',
    kind: SscSectionKind.short,
    itemCount: 7,
    answerCount: 5,
    marks: 10,
  ),
];

const List<PatternSection> _ictSections = <PatternSection>[
  PatternSection(
    label: 'MCQ',
    kind: SscSectionKind.mcq,
    itemCount: 15,
    answerCount: 15,
    marks: 15,
  ),
  PatternSection(
    label: 'Short',
    kind: SscSectionKind.short,
    itemCount: 8,
    answerCount: 5,
    marks: 10,
  ),
];

const List<PatternSection> _bangla1stSections = <PatternSection>[
  PatternSection(
    label: 'MCQ',
    kind: SscSectionKind.mcq,
    itemCount: 30,
    answerCount: 30,
    marks: 30,
    groups: <PatternGroup>[
      PatternGroup(label: 'Prose (গদ্য)', minItems: 15, maxItems: 15),
      PatternGroup(label: 'Poetry (কবিতা)', minItems: 15, maxItems: 15),
    ],
  ),
  PatternSection(
    label: 'CQ',
    kind: SscSectionKind.cq,
    itemCount: 8,
    answerCount: 5,
    marks: 50,
    groups: <PatternGroup>[
      PatternGroup(
        label: 'Prose (গদ্য)',
        minItems: 4,
        maxItems: 4,
        minAnswer: 2,
      ),
      PatternGroup(
        label: 'Poetry (কবিতা)',
        minItems: 4,
        maxItems: 4,
        minAnswer: 2,
      ),
    ],
  ),
  PatternSection(
    label: 'Sahapath',
    kind: SscSectionKind.sahapath,
    itemCount: 4,
    answerCount: 2,
    marks: 20,
    groups: <PatternGroup>[
      PatternGroup(
        label: 'Novel (উপন্যাস)',
        minItems: 2,
        maxItems: 2,
        minAnswer: 1,
      ),
      PatternGroup(
        label: 'Drama (নাটক)',
        minItems: 2,
        maxItems: 2,
        minAnswer: 1,
      ),
    ],
  ),
];

const List<PatternSection> _bangla2ndSections = <PatternSection>[
  PatternSection(
    label: 'MCQ',
    kind: SscSectionKind.mcq,
    itemCount: 30,
    answerCount: 30,
    marks: 30,
  ),
  PatternSection(
    label: 'Written',
    kind: SscSectionKind.written,
    marks: 70,
    note: 'Item 5 is translation into Bangla (10 marks).',
  ),
];

const List<PatternSection> _english1stSections = <PatternSection>[
  PatternSection(
    label: 'Seen & Unseen passages',
    kind: SscSectionKind.written,
    marks: 50,
    note: 'Reading 70 minus Poem (10) and Stories (10).',
  ),
  PatternSection(
    label: 'Poem (answer 5 of 8)',
    kind: SscSectionKind.written,
    itemCount: 8,
    answerCount: 5,
    marks: 10,
  ),
  PatternSection(
    label: 'Stories (answer 5 of 8)',
    kind: SscSectionKind.written,
    itemCount: 8,
    answerCount: 5,
    marks: 10,
  ),
  PatternSection(
    label: 'Completing the story',
    kind: SscSectionKind.written,
    marks: 15,
  ),
  PatternSection(label: 'Dialogue', kind: SscSectionKind.written, marks: 15),
];

const List<PatternSection> _english2ndSections = <PatternSection>[
  PatternSection(
    label: 'Grammar (9 items)',
    kind: SscSectionKind.written,
    marks: 60,
  ),
  PatternSection(label: 'Paragraph', kind: SscSectionKind.written, marks: 10),
  PatternSection(
    label: 'Email / letter / application',
    kind: SscSectionKind.written,
    marks: 10,
  ),
  PatternSection(
    label: 'Short composition',
    kind: SscSectionKind.written,
    marks: 20,
  ),
];

/// Every SSC 2027 subject the app offers, in picker order.
const List<SscSubjectPattern> kSscSubjectPatterns = <SscSubjectPattern>[
  SscSubjectPattern(
    name: 'Physics',
    theoryMarks: 75,
    practicalMarks: 25,
    durationMinutes: 180,
    sections: _scienceTheory75,
  ),
  SscSubjectPattern(
    name: 'Chemistry',
    theoryMarks: 75,
    practicalMarks: 25,
    durationMinutes: 180,
    sections: _scienceTheory75,
  ),
  SscSubjectPattern(
    name: 'Biology',
    theoryMarks: 75,
    practicalMarks: 25,
    durationMinutes: 180,
    sections: _scienceTheory75,
  ),
  SscSubjectPattern(
    name: 'General Math',
    theoryMarks: 100,
    practicalMarks: 0,
    durationMinutes: 180,
    sections: _generalMathSections,
  ),
  SscSubjectPattern(
    name: 'Higher Math',
    theoryMarks: 75,
    practicalMarks: 25,
    durationMinutes: 180,
    sections: _higherMathTheory75,
  ),
  SscSubjectPattern(
    name: 'Science',
    theoryMarks: 100,
    practicalMarks: 0,
    durationMinutes: 180,
    sections: _generalSection100,
  ),
  SscSubjectPattern(
    name: 'BGS',
    theoryMarks: 100,
    practicalMarks: 0,
    durationMinutes: 180,
    sections: _generalSection100,
  ),
  SscSubjectPattern(
    name: 'Religion',
    theoryMarks: 100,
    practicalMarks: 0,
    durationMinutes: 180,
    sections: _generalSection100,
  ),
  SscSubjectPattern(
    name: 'Arts',
    theoryMarks: 100,
    practicalMarks: 0,
    durationMinutes: 180,
    sections: _generalSection100,
  ),
  SscSubjectPattern(
    name: 'Commerce',
    theoryMarks: 100,
    practicalMarks: 0,
    durationMinutes: 180,
    sections: _generalSection100,
  ),
  SscSubjectPattern(
    name: 'ICT',
    theoryMarks: 25,
    practicalMarks: 25,
    durationMinutes: 40,
    sections: _ictSections,
    note: 'Duration 30–40 minutes.',
  ),
  SscSubjectPattern(
    name: 'Bangla 1st',
    theoryMarks: 100,
    practicalMarks: 0,
    durationMinutes: 180,
    sections: _bangla1stSections,
  ),
  SscSubjectPattern(
    name: 'Bangla 2nd',
    theoryMarks: 100,
    practicalMarks: 0,
    durationMinutes: 180,
    sections: _bangla2ndSections,
  ),
  SscSubjectPattern(
    name: 'English 1st',
    theoryMarks: 100,
    practicalMarks: 0,
    durationMinutes: 180,
    sections: _english1stSections,
  ),
  SscSubjectPattern(
    name: 'English 2nd',
    theoryMarks: 100,
    practicalMarks: 0,
    durationMinutes: 180,
    sections: _english2ndSections,
  ),
];

/// Returns the pattern for [name], or null when the subject is unknown.
SscSubjectPattern? sscPatternFor(String name) {
  for (final SscSubjectPattern p in kSscSubjectPatterns) {
    if (p.name == name) {
      return p;
    }
  }
  return null;
}

/// True when the group sizes can make the section's listed item count.
bool groupsMatchItems(PatternSection section) {
  if (section.groups.isEmpty || section.itemCount == null) {
    return true;
  }
  int minSum = 0;
  int maxSum = 0;
  int minAnswerSum = 0;
  for (final PatternGroup g in section.groups) {
    minSum += g.minItems;
    maxSum += g.maxItems;
    minAnswerSum += g.minAnswer;
  }
  final int items = section.itemCount!;
  final bool itemsFit = minSum <= items && items <= maxSum;
  final bool answersFit =
      section.answerCount == null || minAnswerSum <= section.answerCount!;
  return itemsFit && answersFit;
}
