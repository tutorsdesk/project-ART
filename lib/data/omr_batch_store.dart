import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/prefs_readers.dart';
import '../omr/omr_batch.dart';
import '../omr/omr_report.dart';
import 'local_records.dart';

const String kActiveSittingKey = 'omr_active_v1';
const String kArchivedSittingsKey = 'omr_archive_v1';
const String kActiveBackupKey = 'omr_active_backup_v1';
const String kArchiveBackupKey = 'omr_archive_backup_v1';
const String kExamHistoryBackupKey = 'exam_history_backup_v1';

/// Persists the active sitting and archived sittings. Archiving also writes
/// the Results row, so Results fills in without any extra step.
abstract interface class OmrBatchStore {
  Future<OmBatchSession?> loadActive();

  Future<void> saveActive(OmBatchSession session);

  Future<void> clearActive();

  Future<List<OmBatchSession>> loadArchive();

  /// Saves [session] in the archive, replacing any earlier copy with the same
  /// id, and upserts its Results row.
  Future<void> archive(OmBatchSession session);
}

/// SharedPreferences-backed store. A payload that is not valid JSON is copied
/// to a backup key before it is replaced, so no sitting is silently lost.
final class PrefsOmrBatchStore implements OmrBatchStore {
  const PrefsOmrBatchStore();

  @override
  Future<OmBatchSession?> loadActive() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.readString(kActiveSittingKey, fallback: '');
    if (raw.isEmpty) {
      return null;
    }
    final Object? decoded = await _decode(prefs, raw, kActiveBackupKey);
    return OmBatchSession.tryFromMap(decoded);
  }

  @override
  Future<void> saveActive(OmBatchSession session) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(kActiveSittingKey, jsonEncode(session.toMap()));
  }

  @override
  Future<void> clearActive() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(kActiveSittingKey);
  }

  @override
  Future<List<OmBatchSession>> loadArchive() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.readString(kArchivedSittingsKey, fallback: '');
    if (raw.isEmpty) {
      return const <OmBatchSession>[];
    }
    final Object? decoded = await _decode(prefs, raw, kArchiveBackupKey);
    if (decoded is! List<Object?>) {
      return const <OmBatchSession>[];
    }
    final List<OmBatchSession> rows = <OmBatchSession>[];
    for (final Object? row in decoded) {
      final OmBatchSession? session = OmBatchSession.tryFromMap(row);
      if (session != null) {
        rows.add(session);
      }
    }
    return rows;
  }

  @override
  Future<void> archive(OmBatchSession session) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final String rawArchive =
        prefs.readString(kArchivedSittingsKey, fallback: '');
    final Object? archiveDecoded = rawArchive.isEmpty
        ? const <Object?>[]
        : await _decode(prefs, rawArchive, kArchiveBackupKey);
    final List<Object?> archiveRows = <Object?>[
      session.toMap(),
      if (archiveDecoded is List<Object?>)
        for (final Object? row in archiveDecoded)
          if (!_hasId(row, session.id)) row,
    ];
    await prefs.setString(kArchivedSittingsKey, jsonEncode(archiveRows));

    final String rawHistory = prefs.readString(kExamHistoryKey, fallback: '');
    final Object? historyDecoded = rawHistory.isEmpty
        ? const <Object?>[]
        : await _decode(prefs, rawHistory, kExamHistoryBackupKey);
    final int score = BatchStats.of(session).averagePercent ?? 0;
    final int unclear = session.sheets.fold<int>(
      0,
      (int total, ScannedSheet s) => total + s.unclearCount,
    );
    final ExamRecord record = ExamRecord(
      id: session.id,
      title: session.title,
      scorePercent: score,
      unclearMarks: unclear,
    );
    final List<Object?> historyRows = <Object?>[
      record.toMap(),
      if (historyDecoded is List<Object?>)
        for (final Object? row in historyDecoded)
          if (!_hasId(row, session.id)) row,
    ];
    await prefs.setString(kExamHistoryKey, jsonEncode(historyRows));
  }

  /// Decodes [raw]. On invalid JSON, keeps a copy under [backupKey] and
  /// returns null.
  static Future<Object?> _decode(
    SharedPreferences prefs,
    String raw,
    String backupKey,
  ) async {
    try {
      return jsonDecode(raw);
    } on FormatException {
      await prefs.setString(backupKey, raw);
      return null;
    }
  }

  static bool _hasId(Object? row, String id) {
    return row is Map<String, Object?> && row['id'] == id;
  }
}
