import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/data/local_records.dart';
import 'package:pathdan/features/results/results_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_stores.dart';

const ExamRecord _math = ExamRecord(
  id: 'm1',
  title: 'Grade 9 Math',
  scorePercent: 80,
  unclearMarks: 1,
);

void main() {
  testWidgets('error state is recoverable', (WidgetTester tester) async {
    final FakeExamStore store = FakeExamStore(
      rows: const <ExamRecord>[_math],
      failFirstCall: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ResultsTab(exams: store, refreshToken: 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load results.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load results.'), findsNothing);
    expect(find.text('Grade 9 Math'), findsOneWidget);
    expect(find.text('Review 1 unclear'), findsOneWidget);
  });

  testWidgets('corrupt row is skipped', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kExamHistoryKey: jsonEncode(<Object?>[
        <String, Object?>{
          'id': 'm1',
          'title': 'Grade 9 Math',
          'scorePercent': 80,
          'unclearMarks': 0,
        },
        'corrupt row',
      ]),
    });
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ResultsTab(exams: PrefsExamStore(), refreshToken: 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Grade 9 Math'), findsOneWidget);
  });

  testWidgets('unreadable payload shows error', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kExamHistoryKey: '{broken',
    });
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ResultsTab(exams: PrefsExamStore(), refreshToken: 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load results.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
