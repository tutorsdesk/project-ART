import 'package:pathdan/data/local_records.dart';
import 'package:pathdan/data/paper_document_store.dart';
import 'package:pathdan/paper/paper_document.dart';

/// In-memory paper store for widget tests. Saved papers go to the front.
final class FakePaperStore implements PaperStore {
  FakePaperStore([List<PaperSummary>? rows]) : rows = rows ?? <PaperSummary>[];

  final List<PaperSummary> rows;

  @override
  Future<List<PaperSummary>> loadPapers() async => List<PaperSummary>.of(rows);

  @override
  Future<void> savePaper(PaperSummary paper) async {
    rows.insert(0, paper);
  }

  @override
  Future<void> updatePaper(PaperSummary paper) async {
    final int at = rows.indexWhere((PaperSummary p) => p.id == paper.id);
    if (at >= 0) {
      rows[at] = paper;
    }
  }

  @override
  Future<void> deletePaper(String id) async {
    rows.removeWhere((PaperSummary p) => p.id == id);
  }
}

/// In-memory document store for widget tests.
final class FakePaperDocumentStore implements PaperDocumentStore {
  final Map<String, PaperDocument> docs = <String, PaperDocument>{};

  @override
  Future<PaperDocument?> loadDocument(String id) async => docs[id];

  @override
  Future<void> saveDocument(PaperDocument doc) async {
    docs[doc.id] = doc;
  }

  @override
  Future<void> deleteDocument(String id) async {
    docs.remove(id);
  }
}

/// Exam store that can fail on its first call, then recover.
final class FakeExamStore implements ExamStore {
  FakeExamStore({
    this.rows = const <ExamRecord>[],
    this.failFirstCall = false,
  });

  final List<ExamRecord> rows;
  final bool failFirstCall;
  int calls = 0;

  @override
  Future<List<ExamRecord>> loadExams() async {
    calls += 1;
    if (failFirstCall && calls == 1) {
      throw StateError('simulated load failure');
    }
    return rows;
  }
}
