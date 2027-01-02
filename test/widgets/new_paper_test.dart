import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/data/local_records.dart';
import 'package:pathdan/features/paper/new_paper_screen.dart';

import '../support/fake_stores.dart';

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _openScreen(WidgetTester tester, FakePaperStore store) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (BuildContext context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push<bool>(
              MaterialPageRoute<bool>(
                builder: (BuildContext _) => NewPaperScreen(
                  papers: store,
                  documents: FakePaperDocumentStore(),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

FilledButton _createButton(WidgetTester tester) {
  return tester.widget<FilledButton>(find.byType(FilledButton));
}

void main() {
  testWidgets('Create needs a title and a chapter or All chapters',
      (WidgetTester tester) async {
    _useTallView(tester);
    final FakePaperStore store = FakePaperStore();
    await _openScreen(tester, store);

    expect(_createButton(tester).onPressed, isNull);

    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Physics Term Test',
    );
    await tester.pump();
    expect(_createButton(tester).onPressed, isNull);

    await tester.tap(find.text('All chapters'));
    await tester.pump();
    expect(_createButton(tester).onPressed, isNotNull);
  });

  testWidgets('a chapter also enables Create', (WidgetTester tester) async {
    _useTallView(tester);
    await _openScreen(tester, FakePaperStore());
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Unit test',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Chapter'),
      'Motion',
    );
    await tester.tap(find.byTooltip('Add chapter'));
    await tester.pump();
    expect(_createButton(tester).onPressed, isNotNull);
  });

  testWidgets('Physics prefills the SSC counts and Create saves a draft',
      (WidgetTester tester) async {
    _useTallView(tester);
    final FakePaperStore store = FakePaperStore();
    await _openScreen(tester, store);

    await tester.tap(find.text('Physics'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Physics Term Test',
    );
    await tester.tap(find.text('All chapters'));
    await tester.pump();
    await tester.tap(find.text('Create Paper →'));
    await tester.pumpAndSettle();

    expect(store.rows.length, 1);
    final PaperSummary saved = store.rows.single;
    expect(saved.title, 'Physics Term Test');
    expect(saved.status, PaperStatus.draft);
    expect(saved.subject, 'Physics');
    expect(saved.mcqCount, 25);
    expect(saved.cqCount, 7);
    expect(saved.shortCount, 7);
    expect(saved.allChapters, isTrue);
  });
}
