import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/features/omr_scan/share_results_sheet.dart';
import 'package:pathdan/omr/omr_batch.dart';

import '../support/test_view.dart';
import 'omr_sitting_fixtures.dart';

void main() {
  testWidgets('Include all students toggles the WhatsApp preview', (
    WidgetTester tester,
  ) async {
    useTallView(tester, height: 1400);
    final OmBatchSession session = OmBatchSession(
      id: 's1',
      title: 'Physics',
      questionCount: 15,
      answerKey: kFixtureKey,
      sheets: <ScannedSheet>[
        fixtureSheet('a', '1'),
        fixtureSheet('b', '2', wrong: <int>[3]),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => showShareResultsSheet(
              context,
              session: session,
              roster: kFixtureRoster,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final Finder preview = find.byKey(const Key('share-preview'));
    String previewText() => tester
        .widget<Text>(find.descendant(of: preview, matching: find.byType(Text)))
        .data!;

    expect(previewText(), contains('Physics (15Q)'));
    expect(previewText(), isNot(contains('All students:')));

    await tester.tap(find.text('Include all students'));
    await tester.pumpAndSettle();

    expect(previewText(), contains('All students:'));
    expect(find.text('Copy Text'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });
}
