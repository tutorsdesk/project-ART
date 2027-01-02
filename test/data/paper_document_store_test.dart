import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/data/local_records.dart';
import 'package:pathdan/data/paper_document_store.dart';
import 'package:pathdan/paper/paper_document.dart';
import 'package:shared_preferences/shared_preferences.dart';

PaperDocument _doc(String id, String title) {
  return PaperDocument(
    id: id,
    title: title,
    subject: 'Physics',
    year: '2027',
    timeLimitMinutes: 180,
    questions: const <PaperQuestion>[
      PaperQuestion(id: 'q1', kind: QuestionKind.mcq, text: 'Hi', marks: 1),
    ],
  );
}

PaperSummary _summary(String id, String title) => PaperSummary(
      id: id,
      title: title,
      status: PaperStatus.draft,
      questionCount: 1,
      subject: 'Physics',
      mcqCount: 1,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('documents persist and reload with their questions', () async {
    const PrefsPaperDocumentStore store = PrefsPaperDocumentStore();
    await store.saveDocument(_doc('p1', 'First'));
    final PaperDocument? back = await store.loadDocument('p1');
    expect(back, isNotNull);
    expect(back!.title, 'First');
    expect(back.questions.single.text, 'Hi');
  });

  test('saving the same id replaces the document', () async {
    const PrefsPaperDocumentStore store = PrefsPaperDocumentStore();
    await store.saveDocument(_doc('p1', 'First'));
    await store.saveDocument(_doc('p1', 'Renamed'));
    expect((await store.loadDocument('p1'))!.title, 'Renamed');
  });

  test('deleting a document removes only that document', () async {
    const PrefsPaperDocumentStore store = PrefsPaperDocumentStore();
    await store.saveDocument(_doc('p1', 'One'));
    await store.saveDocument(_doc('p2', 'Two'));
    await store.deleteDocument('p1');
    expect(await store.loadDocument('p1'), isNull);
    expect((await store.loadDocument('p2'))!.title, 'Two');
  });

  test('a corrupt stored payload reads as no documents', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kPaperDocsKey: '{"not": "a list"}',
    });
    const PrefsPaperDocumentStore store = PrefsPaperDocumentStore();
    expect(await store.loadDocument('p1'), isNull);
  });

  test('updatePaper replaces one index row in place', () async {
    const PrefsPaperStore store = PrefsPaperStore();
    await store.savePaper(_summary('1', 'One'));
    await store.savePaper(_summary('2', 'Two'));
    await store.updatePaper(_summary('1', 'One edited'));
    final List<PaperSummary> rows = await store.loadPapers();
    expect(rows.map((PaperSummary p) => p.title), <String>[
      'Two',
      'One edited',
    ]);
  });

  test('deletePaper removes one index row', () async {
    const PrefsPaperStore store = PrefsPaperStore();
    await store.savePaper(_summary('1', 'One'));
    await store.savePaper(_summary('2', 'Two'));
    await store.deletePaper('2');
    final List<PaperSummary> rows = await store.loadPapers();
    expect(rows.map((PaperSummary p) => p.id), <String>['1']);
  });
}
