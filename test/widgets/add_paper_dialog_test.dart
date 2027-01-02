import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/data/local_records.dart';
import 'package:pathdan/features/papers/papers_tab.dart';

import '../support/fake_stores.dart';

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _openPapers(
  WidgetTester tester, {
  required FakePaperStore papers,
  required FakePaperDocumentStore documents,
}) async {
  _useTallView(tester);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: PapersTab(
          papers: papers,
          documents: documents,
          refreshToken: 0,
          onNewPaper: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openDialog(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Add a paper'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the Year field defaults to the current year', (
    WidgetTester tester,
  ) async {
    await _openPapers(
      tester,
      papers: FakePaperStore(),
      documents: FakePaperDocumentStore(),
    );
    await _openDialog(tester);
    expect(find.text('Add a Paper'), findsOneWidget);
    final TextField year = tester.widget<TextField>(
      find.byKey(const ValueKey<String>('add-paper-year')),
    );
    expect(year.controller!.text, DateTime.now().year.toString());
  });

  testWidgets('an invalid year shows an error and blocks the source', (
    WidgetTester tester,
  ) async {
    final FakePaperStore papers = FakePaperStore();
    await _openPapers(
      tester,
      papers: papers,
      documents: FakePaperDocumentStore(),
    );
    await _openDialog(tester);
    await tester.enterText(
      find.byKey(const ValueKey<String>('add-paper-title')),
      'Term',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('add-paper-year')),
      '1999',
    );
    await tester.pump();
    expect(
      find.text('Year must be between 2000 and 2100.'),
      findsOneWidget,
    );
    await tester.tap(find.text('From PDF'));
    await tester.pumpAndSettle();
    expect(find.text('Add a Paper'), findsOneWidget);
    expect(papers.rows, isEmpty);
  });

  testWidgets('an empty title is required before choosing a source', (
    WidgetTester tester,
  ) async {
    await _openPapers(
      tester,
      papers: FakePaperStore(),
      documents: FakePaperDocumentStore(),
    );
    await _openDialog(tester);
    await tester.tap(find.text('From PDF'));
    await tester.pump();
    expect(find.text('Enter a paper title.'), findsOneWidget);
    expect(find.text('Add a Paper'), findsOneWidget);
  });

  testWidgets('Cancel closes the dialog without creating a paper', (
    WidgetTester tester,
  ) async {
    final FakePaperStore papers = FakePaperStore();
    await _openPapers(
      tester,
      papers: papers,
      documents: FakePaperDocumentStore(),
    );
    await _openDialog(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Add a Paper'), findsNothing);
    expect(papers.rows, isEmpty);
  });

  testWidgets('a valid PDF choice creates a draft and opens the editor', (
    WidgetTester tester,
  ) async {
    final FakePaperStore papers = FakePaperStore();
    final FakePaperDocumentStore docs = FakePaperDocumentStore();
    await _openPapers(tester, papers: papers, documents: docs);
    await _openDialog(tester);
    await tester.enterText(
      find.byKey(const ValueKey<String>('add-paper-title')),
      'Chem Mid',
    );
    await tester.tap(find.text('From PDF'));
    await tester.pumpAndSettle();

    expect(find.text('Add a Paper'), findsNothing);
    expect(papers.rows.single.title, 'Chem Mid');
    expect(docs.docs.length, 1);
    expect(find.text('Add Q'), findsOneWidget);
  });

  testWidgets('Papers → Edit opens the editor for that paper', (
    WidgetTester tester,
  ) async {
    const PaperSummary paper = PaperSummary(
      id: 'p9',
      title: 'Biology Unit',
      status: PaperStatus.draft,
      questionCount: 0,
      subject: 'Biology',
    );
    await _openPapers(
      tester,
      papers: FakePaperStore(<PaperSummary>[paper]),
      documents: FakePaperDocumentStore(),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Add Q'), findsOneWidget);
    final TextField title = tester.widget<TextField>(
      find.byKey(const ValueKey<String>('editor-title')),
    );
    expect(title.controller!.text, 'Biology Unit');
  });
}
