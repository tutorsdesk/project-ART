import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/data/local_records.dart';
import 'package:pathdan/features/paper_editor/paper_editor_screen.dart';

import '../support/fake_stores.dart';

PaperSummary _paper() => const PaperSummary(
      id: 'p1',
      title: 'Physics Term',
      status: PaperStatus.draft,
      questionCount: 0,
      subject: 'Physics',
      durationMinutes: 180,
    );

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<FakePaperDocumentStore> _openEditor(
  WidgetTester tester, {
  FakePaperStore? papers,
}) async {
  _useTallView(tester);
  final FakePaperDocumentStore docs = FakePaperDocumentStore();
  await tester.pumpWidget(
    MaterialApp(
      home: PaperEditorScreen(
        summary: _paper(),
        papers: papers ?? FakePaperStore(<PaperSummary>[_paper()]),
        documents: docs,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return docs;
}

void main() {
  testWidgets('the Quick Edit bar offers all five actions', (
    WidgetTester tester,
  ) async {
    await _openEditor(tester);
    for (final String label in <String>[
      'Add Q',
      'Reorder',
      'Text',
      'Print PDF',
      'Print OMR',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('a new MCQ is added, edited, and undone', (
    WidgetTester tester,
  ) async {
    final FakePaperDocumentStore docs = await _openEditor(tester);
    expect(find.text('No questions yet. Tap Add Q to start.'), findsOneWidget);

    await tester.tap(find.text('Add Q'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('add-mcq')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('question-text')),
      'Unit of force?',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Unit of force?'), findsOneWidget);
    expect(docs.docs['p1']!.questions.single.text, 'Unit of force?');

    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Unit of force?'), findsNothing);
    expect(find.textContaining('(empty question)'), findsOneWidget);
  });

  testWidgets('Print OMR explains that MCQs are needed first', (
    WidgetTester tester,
  ) async {
    await _openEditor(tester);
    await tester.tap(find.text('Print OMR'));
    await tester.pump();
    expect(
      find.text('Add MCQs before printing an OMR sheet.'),
      findsOneWidget,
    );
  });
}
