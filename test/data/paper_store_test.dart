import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/data/local_records.dart';
import 'package:shared_preferences/shared_preferences.dart';

PaperSummary _paper(String id) => PaperSummary(
      id: id,
      title: 'Paper $id',
      status: PaperStatus.draft,
      questionCount: 40,
      subject: 'Physics',
      mcqCount: 25,
      cqCount: 7,
      shortCount: 7,
      durationMinutes: 180,
      chapters: const <String>['Motion'],
      includeOmr: true,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('saved papers round-trip with their subject and counts', () async {
    const PrefsPaperStore store = PrefsPaperStore();
    await store.savePaper(_paper('1'));
    final List<PaperSummary> rows = await store.loadPapers();
    expect(rows.single.subject, 'Physics');
    expect(rows.single.mcqCount, 25);
    expect(rows.single.chapters, <String>['Motion']);
    expect(rows.single.includeOmr, isTrue);
  });

  test('the newest saved paper comes first', () async {
    const PrefsPaperStore store = PrefsPaperStore();
    await store.savePaper(_paper('1'));
    await store.savePaper(_paper('2'));
    final List<PaperSummary> rows = await store.loadPapers();
    expect(rows.map((PaperSummary p) => p.id).toList(), <String>['2', '1']);
  });
}
