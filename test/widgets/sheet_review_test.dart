import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/features/omr_scan/sheet_preview.dart';
import 'package:pathdan/features/omr_scan/sheet_review_screen.dart';
import 'package:pathdan/omr/omr_batch.dart';
import 'package:pathdan/theme/design_tokens.dart';

import '../support/test_view.dart';
import 'omr_sitting_fixtures.dart';

/// Sheet a: roll '1?23456789' (unclear digit 2), Q2 unclear.
ScannedSheet _a() => fixtureSheet(
      'a',
      '1?23456789',
      answerOverride: 'A?',
    );

void main() {
  testWidgets('legend, header pill and roll boxes render', (
    WidgetTester tester,
  ) async {
    useTallView(tester, height: 2400);
    seedOmrPrefs(
      sheets: <ScannedSheet>[_a(), fixtureSheet('b', '1?')],
      linkRoster: false,
    );
    await tester.pumpWidget(
      const MaterialApp(home: SheetReviewScreen(sheetId: 'a')),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 of 2 unclear'), findsOneWidget);
    expect(find.text('Review Grading'), findsOneWidget);
    for (final String label in <String>[
      'Correct',
      'Wrong',
      'Review',
      'Roll',
      'Set',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.byKey(const ValueKey<String>('roll-1')), findsOneWidget);
  });

  testWidgets('Save roll stays disabled until a roll box changes', (
    WidgetTester tester,
  ) async {
    useTallView(tester, height: 2400);
    seedOmrPrefs(
      sheets: <ScannedSheet>[_a(), fixtureSheet('b', '1?')],
      linkRoster: false,
    );
    await tester.pumpWidget(
      const MaterialApp(home: SheetReviewScreen(sheetId: 'a')),
    );
    await tester.pumpAndSettle();

    OutlinedButton save() => tester.widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, 'Save roll'),
        );
    expect(save().onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey<String>('roll-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, '7'));
    await tester.pumpAndSettle();

    expect(save().onPressed, isNotNull);
  });

  testWidgets('keypad is inert until a roll box is selected', (
    WidgetTester tester,
  ) async {
    useTallView(tester, height: 2400);
    seedOmrPrefs(sheets: <ScannedSheet>[_a()], linkRoster: false);
    await tester.pumpWidget(
      const MaterialApp(home: SheetReviewScreen(sheetId: 'a')),
    );
    await tester.pumpAndSettle();

    final OutlinedButton zero = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, '0'),
    );
    expect(zero.onPressed, isNull);
    expect(find.widgetWithText(OutlinedButton, 'Unreadable'), findsOneWidget);
  });

  testWidgets('question grid scrolls horizontally, Q1 left of Q2', (
    WidgetTester tester,
  ) async {
    useTallView(tester, height: 2400);
    seedOmrPrefs(sheets: <ScannedSheet>[_a()], linkRoster: false);
    await tester.pumpWidget(
      const MaterialApp(home: SheetReviewScreen(sheetId: 'a')),
    );
    await tester.pumpAndSettle();

    final Finder horizontal = find.byWidgetPredicate(
      (Widget w) => w is ListView && w.scrollDirection == Axis.horizontal,
    );
    expect(horizontal, findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Q1')).dx,
      lessThan(tester.getTopLeft(find.text('Q2')).dx),
    );
  });

  testWidgets('Next Unclear moves to the next unclear sheet', (
    WidgetTester tester,
  ) async {
    useTallView(tester, height: 2400);
    seedOmrPrefs(
      sheets: <ScannedSheet>[_a(), fixtureSheet('b', '1?')],
      linkRoster: false,
    );
    await tester.pumpWidget(
      const MaterialApp(home: SheetReviewScreen(sheetId: 'a')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Next Unclear →'), findsOneWidget);
    await tester.tap(find.text('Next Unclear →'));
    await tester.pumpAndSettle();

    expect(find.text('Roll 1?'), findsOneWidget);
  });

  testWidgets('the last unclear sheet ends with Done', (
    WidgetTester tester,
  ) async {
    useTallView(tester, height: 2400);
    seedOmrPrefs(
      sheets: <ScannedSheet>[_a(), fixtureSheet('b', '2')],
      linkRoster: false,
    );
    await tester.pumpWidget(
      const MaterialApp(home: SheetReviewScreen(sheetId: 'a')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Done ✓'), findsOneWidget);
    expect(find.text('Next Unclear →'), findsNothing);
  });

  test('answer grades: blank-safe, unclear is review', () {
    expect(gradeAnswer('A', 'A'), AnswerGrade.correct);
    expect(gradeAnswer('B', 'A'), AnswerGrade.wrong);
    expect(gradeAnswer('-', 'A'), AnswerGrade.wrong);
    expect(gradeAnswer('?', 'A'), AnswerGrade.review);
    expect(GradeStyle.of(AnswerGrade.review).ink, TdColors.gradeReview);
  });
}
