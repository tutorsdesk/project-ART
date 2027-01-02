import 'package:pathdan/data/local_records.dart';

/// In-memory paper store for widget tests.
final class FakePaperStore implements PaperStore {
  FakePaperStore([this.rows = const <PaperSummary>[]]);

  final List<PaperSummary> rows;

  @override
  Future<List<PaperSummary>> loadPapers() async => rows;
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
