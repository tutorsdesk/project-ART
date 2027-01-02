import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/prefs_readers.dart';
import '../paper/paper_document.dart';

/// Full paper documents (questions and layout), stored apart from the
/// lightweight [PaperSummary] index so the Papers list stays small.
const String kPaperDocsKey = 'paper_docs_v1';

abstract interface class PaperDocumentStore {
  Future<PaperDocument?> loadDocument(String id);

  /// Inserts or replaces the document with the same id.
  Future<void> saveDocument(PaperDocument doc);

  Future<void> deleteDocument(String id);
}

/// SharedPreferences-backed store. Corrupt rows are skipped, not thrown.
final class PrefsPaperDocumentStore implements PaperDocumentStore {
  const PrefsPaperDocumentStore();

  Future<Map<String, Map<String, Object?>>> _readAll() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.readString(kPaperDocsKey, fallback: '');
    final Map<String, Map<String, Object?>> out =
        <String, Map<String, Object?>>{};
    if (raw.isEmpty) {
      return out;
    }
    final Object? decoded = jsonDecode(raw);
    if (decoded is! List<Object?>) {
      return out;
    }
    for (final Object? row in decoded) {
      if (row is Map<String, Object?> && row['id'] is String) {
        out[row['id']! as String] = row;
      }
    }
    return out;
  }

  Future<void> _writeAll(Map<String, Map<String, Object?>> rows) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPaperDocsKey, jsonEncode(rows.values.toList()));
  }

  @override
  Future<PaperDocument?> loadDocument(String id) async {
    final Map<String, Map<String, Object?>> rows = await _readAll();
    final Map<String, Object?>? row = rows[id];
    return row == null ? null : PaperDocument.tryFromMap(row);
  }

  @override
  Future<void> saveDocument(PaperDocument doc) async {
    final Map<String, Map<String, Object?>> rows = await _readAll();
    rows[doc.id] = doc.toMap();
    await _writeAll(rows);
  }

  @override
  Future<void> deleteDocument(String id) async {
    final Map<String, Map<String, Object?>> rows = await _readAll();
    rows.remove(id);
    await _writeAll(rows);
  }
}
