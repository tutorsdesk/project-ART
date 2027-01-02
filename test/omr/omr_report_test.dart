import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/omr/omr_batch.dart';
import 'package:pathdan/omr/omr_report.dart';
import 'package:pathdan/roster/om_roster.dart';

const String _key = 'AAAAAAAAAAAAAAA';

/// Sheet with every answer 'A' except the questions in [wrong] (1-based),
/// which are marked 'B'.
ScannedSheet _sheet(String id, String roll, {List<int> wrong = const []}) {
  final List<String> answers = List<String>.filled(15, 'A');
  for (final int q in wrong) {
    answers[q - 1] = 'B';
  }
  return ScannedSheet(
    id: id,
    roll: roll,
    answers: answers.join(),
    setLetter: 'A',
  );
}

OmBatchSession _sitting(List<ScannedSheet> sheets) {
  return OmBatchSession(
    id: 's1',
    title: 'Physics',
    questionCount: 15,
    answerKey: _key,
    sheets: sheets,
  );
}

const OmRoster _roster = OmRoster(
  id: 'r1',
  name: 'Class 9',
  entries: <RosterEntry>[
    RosterEntry(roll: '1', name: 'Rahim'),
    RosterEntry(roll: '2', name: 'Karim'),
    RosterEntry(roll: '3', name: 'Sumi'),
    RosterEntry(roll: '4', name: 'Nila'),
  ],
);

void main() {
  group('question miss rate', () {
    test('worst questions come first, and over 50% is flagged', () {
      final OmBatchSession s = _sitting(<ScannedSheet>[
        _sheet('1', '1', wrong: <int>[3, 10]),
        _sheet('2', '2', wrong: <int>[3]),
        _sheet('3', '3'),
      ]);

      final List<QuestionMiss> rows = questionMissRates(s);

      expect(rows.first.number, 3);
      expect(rows.first.missed, 2);
      expect(rows.first.overHalf, isTrue);
      expect(rows[1].number, 10);
      expect(rows[1].overHalf, isFalse);
    });

    test('ties keep question order', () {
      final OmBatchSession s = _sitting(<ScannedSheet>[
        _sheet('1', '1', wrong: <int>[7, 2]),
        _sheet('2', '2'),
      ]);

      final List<int> order = <int>[
        for (final QuestionMiss m in questionMissRates(s).take(2)) m.number,
      ];

      expect(order, <int>[2, 7]);
    });

    test('exactly half missed is not over 50%', () {
      final OmBatchSession s = _sitting(<ScannedSheet>[
        _sheet('1', '1', wrong: <int>[5]),
        _sheet('2', '2'),
      ]);

      final QuestionMiss q5 = questionMissRates(s).firstWhere(
        (QuestionMiss m) => m.number == 5,
      );

      expect(q5.percent, 50);
      expect(q5.overHalf, isFalse);
    });

    test('no rows without a full key', () {
      final OmBatchSession s = OmBatchSession(
        id: 's',
        title: 'T',
        questionCount: 15,
        answerKey: '',
        sheets: <ScannedSheet>[_sheet('1', '1')],
      );
      expect(questionMissRates(s), isEmpty);
    });
  });

  test('top students are sorted by score, ties go to the lower roll', () {
    final OmBatchSession s = _sitting(<ScannedSheet>[
      _sheet('1', '9', wrong: <int>[1]),
      _sheet('2', '4'),
      _sheet('3', '2'),
      _sheet('4', '7', wrong: <int>[1]),
    ]);

    final List<String> rolls = <String>[
      for (final StudentResult r in topStudents(studentResults(s))) r.roll,
    ];

    expect(rolls, <String>['2', '4', '7', '9']);
  });

  test('roster names match rolls written with leading zeros or Bengali digits',
      () {
    expect(rosterNameFor(_roster, '0001'), 'Rahim');
    expect(rosterNameFor(_roster, '০২'), 'Karim');
    expect(rosterNameFor(_roster, '1?'), '');
  });

  test('absent students are roster entries with no sheet', () {
    final OmBatchSession s = _sitting(<ScannedSheet>[
      _sheet('1', '1'),
      _sheet('2', '3'),
    ]);

    final List<String> absent = <String>[
      for (final RosterEntry e in absentStudents(s, _roster)) e.roll,
    ];

    expect(absent, <String>['2', '4']);
    expect(absentStudents(s, null), isEmpty);
  });

  group('WhatsApp report', () {
    final OmBatchSession s = _sitting(<ScannedSheet>[
      _sheet('1', '1'),
      _sheet('2', '2', wrong: <int>[3]),
      _sheet('3', '3', wrong: <int>[3, 4]),
    ]);

    test('summary lines include average, high, low, absent and misses', () {
      final String text = buildWhatsAppReport(s, roster: _roster);

      expect(text, contains('Physics (15Q)'));
      expect(text, contains('Scanned: 3'));
      expect(text, contains('Average: 93%'));
      expect(text, contains('High: 100%  Low: 87%'));
      expect(text, contains('Absent: 1'));
      expect(text, contains('Top 5:'));
      expect(text, contains('1. Rahim (1) - 100%'));
      expect(text, contains('Q3 - 67% missed'));
      expect(text, isNot(contains('Q4 - ')));
      expect(text, isNot(contains('All students:')));
    });

    test('include all students adds the full list in roll order', () {
      final String text = buildWhatsAppReport(
        s,
        roster: _roster,
        includeAllStudents: true,
      );

      expect(text, contains('All students:'));
      final int first = text.indexOf('Rahim (1) - 100%', text.indexOf('All'));
      final int second = text.indexOf('(2) - 93%', first);
      expect(first, greaterThan(0));
      expect(second, greaterThan(first));
    });

    test('no roster means no absent line', () {
      final String text = buildWhatsAppReport(s);
      expect(text, isNot(contains('Absent')));
    });
  });
}
