import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/features/omr_scan/batch_summary_screen.dart';
import 'package:pathdan/omr/omr_batch.dart';
import 'package:pathdan/widgets/td_top_bar.dart';
import 'package:pathdan/widgets/td_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_view.dart';
import 'omr_sitting_fixtures.dart';

void main() {
  testWidgets('stats, unclear CTA, students and absentees render', (
    WidgetTester tester,
  ) async {
    useTallView(tester, height: 4000);
    // Roll 1 clean (100%). Roll 2 misses Q3 (93%). Roll "3?" is unclear and
    // also misses Q3 (93%). Average 95%. Sumi (3) and Nila (4) are absent.
    seedOmrPrefs(
      sheets: <ScannedSheet>[
        fixtureSheet('a', '1'),
        fixtureSheet('b', '2', wrong: <int>[3]),
        fixtureSheet('c', '3?', wrong: <int>[3]),
      ],
    );
    await tester.pumpWidget(const MaterialApp(home: BatchSummaryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Scanned'), findsOneWidget);
    expect(find.text('Avg Score'), findsOneWidget);
    expect(find.text('95%'), findsOneWidget);
    expect(find.text('Review 1 unclear'), findsOneWidget);
    expect(find.text('Absent (2)'), findsOneWidget);
    expect(find.text('Sumi'), findsOneWidget);
    expect(find.text('Nila'), findsOneWidget);
    expect(find.text('Rahim'), findsOneWidget);
    expect(find.widgetWithText(TdPill, 'Unclear'), findsOneWidget);
  });

  testWidgets('worst question is listed first and flagged over 50%', (
    WidgetTester tester,
  ) async {
    useTallView(tester, height: 4000);
    seedOmrPrefs(
      sheets: <ScannedSheet>[
        fixtureSheet('a', '1', wrong: <int>[10]),
        fixtureSheet('b', '2', wrong: <int>[3]),
        fixtureSheet('c', '3', wrong: <int>[3]),
      ],
    );
    await tester.pumpWidget(const MaterialApp(home: BatchSummaryScreen()));
    await tester.pumpAndSettle();

    final double q3 = tester.getTopLeft(find.text('Q3')).dy;
    final double q1 = tester.getTopLeft(find.text('Q1')).dy;
    expect(q3, lessThan(q1));
    expect(find.text('>50%'), findsOneWidget);
    expect(find.text('2 of 3 wrong · 67%'), findsOneWidget);
  });

  testWidgets('share and export actions are shown at the bottom', (
    WidgetTester tester,
  ) async {
    useTallView(tester, height: 800);
    seedOmrPrefs(sheets: <ScannedSheet>[fixtureSheet('a', '1')]);
    await tester.pumpWidget(const MaterialApp(home: BatchSummaryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Share Summary'), findsOneWidget);
    expect(find.text('Export PDF'), findsOneWidget);
    expect(find.textContaining('unclear'), findsNothing);
  });

  testWidgets('with no active sitting the empty state shows', (
    WidgetTester tester,
  ) async {
    useTallView(tester);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(const MaterialApp(home: BatchSummaryScreen()));
    await tester.pumpAndSettle();

    expect(
      find.text('No active sitting. Scan a sheet to start one.'),
      findsOneWidget,
    );
  });
}
