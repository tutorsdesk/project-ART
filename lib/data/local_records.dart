import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/prefs_readers.dart';

/// Offline-first record storage. Every row is parsed defensively: a corrupt
/// row is skipped, while an unreadable payload throws so the UI can show
/// its error state instead of loading forever.
const String kPapersKey = 'papers_v1';
const String kExamHistoryKey = 'exam_history_v1';

enum PaperStatus { draft, ready, archived }

final class PaperSummary {
  const PaperSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.questionCount,
    this.subject = '',
    this.mcqCount = 0,
    this.cqCount = 0,
    this.shortCount = 0,
    this.durationMinutes = 0,
    this.chapters = const <String>[],
    this.allChapters = false,
    this.includeOmr = false,
  });

  final String id;
  final String title;
  final PaperStatus status;
  final int questionCount;
  final String subject;
  final int mcqCount;
  final int cqCount;
  final int shortCount;
  final int durationMinutes;
  final List<String> chapters;
  final bool allChapters;
  final bool includeOmr;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'status': status.name,
      'questionCount': questionCount,
      'subject': subject,
      'mcqCount': mcqCount,
      'cqCount': cqCount,
      'shortCount': shortCount,
      'durationMinutes': durationMinutes,
      'chapters': chapters,
      'allChapters': allChapters,
      'includeOmr': includeOmr,
    };
  }

  static PaperSummary? tryFromMap(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return null;
    }
    final Object? id = raw['id'];
    final Object? title = raw['title'];
    final Object? status = raw['status'];
    final Object? questions = raw['questionCount'];
    if (id is! String || title is! String || status is! String) {
      return null;
    }
    if (questions is! int || questions < 0) {
      return null;
    }
    PaperStatus? parsed;
    for (final PaperStatus value in PaperStatus.values) {
      if (value.name == status) {
        parsed = value;
      }
    }
    if (parsed == null) {
      return null;
    }
    final Object? subject = raw['subject'];
    final Object? chapters = raw['chapters'];
    return PaperSummary(
      id: id,
      title: title,
      status: parsed,
      questionCount: questions,
      subject: subject is String ? subject : '',
      mcqCount: _intOr(raw['mcqCount']),
      cqCount: _intOr(raw['cqCount']),
      shortCount: _intOr(raw['shortCount']),
      durationMinutes: _intOr(raw['durationMinutes']),
      chapters: chapters is List<Object?>
          ? <String>[
              for (final Object? c in chapters)
                if (c is String) c,
            ]
          : const <String>[],
      allChapters: raw['allChapters'] == true,
      includeOmr: raw['includeOmr'] == true,
    );
  }

  static int _intOr(Object? value) => value is int ? value : 0;
}

final class ExamRecord {
  const ExamRecord({
    required this.id,
    required this.title,
    required this.scorePercent,
    required this.unclearMarks,
  });

  final String id;
  final String title;
  final int scorePercent;
  final int unclearMarks;

  bool get flagged => unclearMarks > 0;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'title': title,
      'scorePercent': scorePercent,
      'unclearMarks': unclearMarks,
    };
  }

  static ExamRecord? tryFromMap(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return null;
    }
    final Object? id = raw['id'];
    final Object? title = raw['title'];
    final Object? score = raw['scorePercent'];
    final Object? unclear = raw['unclearMarks'];
    if (id is! String || title is! String) {
      return null;
    }
    if (score is! int || score < 0 || score > 100) {
      return null;
    }
    if (unclear is! int || unclear < 0) {
      return null;
    }
    return ExamRecord(
      id: id,
      title: title,
      scorePercent: score,
      unclearMarks: unclear,
    );
  }
}

/// Aggregates for the Results stat card.
final class ExamStats {
  const ExamStats({
    required this.graded,
    required this.averageScore,
    required this.flagged,
  });

  factory ExamStats.from(List<ExamRecord> records) {
    if (records.isEmpty) {
      return const ExamStats(graded: 0, averageScore: 0, flagged: 0);
    }
    int total = 0;
    int flagged = 0;
    for (final ExamRecord r in records) {
      total += r.scorePercent;
      if (r.flagged) {
        flagged += 1;
      }
    }
    return ExamStats(
      graded: records.length,
      averageScore: (total / records.length).round(),
      flagged: flagged,
    );
  }

  final int graded;
  final int averageScore;
  final int flagged;
}

abstract interface class PaperStore {
  Future<List<PaperSummary>> loadPapers();

  /// Saves [paper] as the newest entry (first in the list).
  Future<void> savePaper(PaperSummary paper);

  /// Replaces the row with the same id. Does nothing when the id is unknown.
  Future<void> updatePaper(PaperSummary paper);

  /// Removes the row with [id]. Does nothing when the id is unknown.
  Future<void> deletePaper(String id);
}

abstract interface class ExamStore {
  Future<List<ExamRecord>> loadExams();
}

/// Reads and writes papers in SharedPreferences. An empty or missing key
/// means no papers yet.
final class PrefsPaperStore implements PaperStore {
  const PrefsPaperStore();

  @override
  Future<void> savePaper(PaperSummary paper) async {
    final List<PaperSummary> existing = await loadPapers();
    final List<Map<String, Object?>> rows = <Map<String, Object?>>[
      paper.toMap(),
      for (final PaperSummary p in existing) p.toMap(),
    ];
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPapersKey, jsonEncode(rows));
  }

  @override
  Future<void> updatePaper(PaperSummary paper) async {
    final List<PaperSummary> existing = await loadPapers();
    final List<Map<String, Object?>> rows = <Map<String, Object?>>[
      for (final PaperSummary p in existing)
        p.id == paper.id ? paper.toMap() : p.toMap(),
    ];
    await _writeRows(rows);
  }

  @override
  Future<void> deletePaper(String id) async {
    final List<PaperSummary> existing = await loadPapers();
    final List<Map<String, Object?>> rows = <Map<String, Object?>>[
      for (final PaperSummary p in existing)
        if (p.id != id) p.toMap(),
    ];
    await _writeRows(rows);
  }

  Future<void> _writeRows(List<Map<String, Object?>> rows) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(kPapersKey, jsonEncode(rows));
  }

  @override
  Future<List<PaperSummary>> loadPapers() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.readString(kPapersKey, fallback: '');
    if (raw.isEmpty) {
      return const <PaperSummary>[];
    }
    final Object? decoded = jsonDecode(raw);
    if (decoded is! List<Object?>) {
      throw const FormatException('papers payload is not a list');
    }
    final List<PaperSummary> rows = <PaperSummary>[];
    for (final Object? row in decoded) {
      final PaperSummary? paper = PaperSummary.tryFromMap(row);
      if (paper != null) {
        rows.add(paper);
      }
    }
    return rows;
  }
}

/// Reads exam history from SharedPreferences, skipping corrupt rows.
final class PrefsExamStore implements ExamStore {
  const PrefsExamStore();

  @override
  Future<List<ExamRecord>> loadExams() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.readString(kExamHistoryKey, fallback: '');
    if (raw.isEmpty) {
      return const <ExamRecord>[];
    }
    final Object? decoded = jsonDecode(raw);
    if (decoded is! List<Object?>) {
      throw const FormatException('exam history payload is not a list');
    }
    final List<ExamRecord> rows = <ExamRecord>[];
    for (final Object? row in decoded) {
      final ExamRecord? record = ExamRecord.tryFromMap(row);
      if (record != null) {
        rows.add(record);
      }
    }
    return rows;
  }
}
