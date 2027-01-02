import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/data/local_records.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('corrupt rows are skipped', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kExamHistoryKey: jsonEncode(<Object?>[
        <String, Object?>{
          'id': 'a',
          'title': 'Math',
          'scorePercent': 80,
          'unclearMarks': 0,
        },
        'junk',
        <String, Object?>{'id': 'b', 'title': 'Bad', 'scorePercent': 140},
      ]),
    });
    final List<ExamRecord> rows = await const PrefsExamStore().loadExams();
    expect(rows.length, 1);
    expect(rows.single.title, 'Math');
  });

  test('unreadable payload throws', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kExamHistoryKey: 'not json',
    });
    await expectLater(
      const PrefsExamStore().loadExams(),
      throwsA(isA<FormatException>()),
    );
  });

  test('unknown paper status is rejected', () {
    expect(
      PaperSummary.tryFromMap(<String, Object?>{
        'id': 'p',
        'title': 'Physics',
        'status': 'published',
        'questionCount': 30,
      }),
      isNull,
    );
  });

  test('stats: average, graded count and flagged count', () {
    final ExamStats stats = ExamStats.from(const <ExamRecord>[
      ExamRecord(id: '1', title: 'A', scorePercent: 70, unclearMarks: 2),
      ExamRecord(id: '2', title: 'B', scorePercent: 81, unclearMarks: 0),
    ]);
    expect(stats.graded, 2);
    expect(stats.averageScore, 76);
    expect(stats.flagged, 1);
  });
}
