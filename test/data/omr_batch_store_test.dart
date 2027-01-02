import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/data/local_records.dart';
import 'package:pathdan/data/omr_batch_store.dart';
import 'package:pathdan/omr/omr_batch.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _key15 = 'ABCDABCDABCDABC';

OmBatchSession _session({
  String id = 's1',
  List<ScannedSheet> sheets = const <ScannedSheet>[],
}) {
  return OmBatchSession(
    id: id,
    title: 'Physics',
    questionCount: 15,
    answerKey: _key15,
    rosterId: 'r1',
    rosterName: 'Class 9',
    sheets: sheets,
  );
}

const ScannedSheet _clean = ScannedSheet(
  id: 'a',
  roll: '12',
  answers: _key15,
  setLetter: 'A',
);

const ScannedSheet _unclear = ScannedSheet(
  id: 'b',
  roll: '1?',
  answers: 'ABCD?BCDABCDABC?',
  setLetter: 'A',
);

void main() {
  const PrefsOmrBatchStore store = PrefsOmrBatchStore();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('active sitting round-trips through prefs', () async {
    await store.saveActive(_session(sheets: const <ScannedSheet>[_clean]));
    final OmBatchSession? loaded = await store.loadActive();

    expect(loaded, isNotNull);
    expect(loaded!.title, 'Physics');
    expect(loaded.rosterName, 'Class 9');
    expect(loaded.sheets.single.roll, '12');
    expect(loaded.hasFullKey, isTrue);
  });

  test('clearActive removes the sitting', () async {
    await store.saveActive(_session());
    await store.clearActive();
    expect(await store.loadActive(), isNull);
  });

  test('a corrupt sheet row is skipped and the rest of the sitting loads',
      () async {
    final Map<String, Object?> raw = _session(
      sheets: const <ScannedSheet>[_clean],
    ).toMap();
    final List<Object?> rows = <Object?>[
      _clean.toMap(),
      <String, Object?>{'id': 'bad', 'roll': 5, 'answers': 'x'},
      'not a map',
      _unclear.toMap(),
    ];
    raw['sheets'] = rows;
    SharedPreferences.setMockInitialValues(<String, Object>{
      kActiveSittingKey: jsonEncode(raw),
    });

    final OmBatchSession? loaded = await store.loadActive();

    expect(loaded, isNotNull);
    expect(loaded!.sheets.map((ScannedSheet s) => s.id), <String>['a', 'b']);
  });

  test('a corrupt header returns null, not a crash', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kActiveSittingKey: jsonEncode(<String, Object?>{
        'id': 's1',
        'title': 'Physics',
        'questionCount': 7,
        'answerKey': _key15,
        'sheets': <Object?>[],
      }),
    });
    expect(await store.loadActive(), isNull);
  });

  test('invalid JSON is kept under a backup key before it is dropped',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kActiveSittingKey: '{not json',
    });

    expect(await store.loadActive(), isNull);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(kActiveBackupKey), '{not json');
  });

  test('archive writes a Results row that the exam store can read', () async {
    await store.archive(_session(sheets: const <ScannedSheet>[_clean]));

    final List<ExamRecord> rows = await const PrefsExamStore().loadExams();

    expect(rows.single.id, 's1');
    expect(rows.single.title, 'Physics');
    expect(rows.single.scorePercent, 100);
    expect(rows.single.unclearMarks, 0);
  });

  test('archiving the same sitting twice replaces its row', () async {
    await store.archive(_session(sheets: const <ScannedSheet>[_clean]));
    await store.archive(
      _session(sheets: const <ScannedSheet>[_clean, _unclear]),
    );

    final List<ExamRecord> rows = await const PrefsExamStore().loadExams();
    final List<OmBatchSession> archive = await store.loadArchive();

    expect(rows, hasLength(1));
    expect(rows.single.unclearMarks, greaterThan(0));
    expect(archive, hasLength(1));
    expect(archive.single.sheets, hasLength(2));
  });

  test('corrupt archive rows are skipped, valid ones kept', () async {
    final Map<String, Object?> good = _session(
      id: 'old',
      sheets: const <ScannedSheet>[_clean],
    ).toMap();
    SharedPreferences.setMockInitialValues(<String, Object>{
      kArchivedSittingsKey: jsonEncode(<Object?>[42, good, null]),
    });

    final List<OmBatchSession> archive = await store.loadArchive();

    expect(archive.map((OmBatchSession s) => s.id), <String>['old']);
  });
}
