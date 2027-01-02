import '../roster/om_roster.dart';
import 'omr_batch.dart';

/// One row in the student list: a scanned sheet with its roster name.
final class StudentResult {
  const StudentResult({
    required this.roll,
    required this.name,
    required this.percent,
    required this.unclearCount,
    required this.inRoster,
  });

  final String roll;
  final String name;
  final int? percent;
  final int unclearCount;

  /// False only when a roster is linked and this clean roll is not on it.
  final bool inRoster;

  String get label => name.isEmpty ? 'Roll $roll' : name;
}

/// Name for a clean roll on [roster], or '' when unknown.
String rosterNameFor(OmRoster? roster, String roll) {
  final String key = rollMatchKey(roll);
  if (roster == null || key.isEmpty) {
    return '';
  }
  for (final RosterEntry e in roster.entries) {
    if (e.roll == key) {
      return e.name;
    }
  }
  return '';
}

/// One row per scanned sheet, in scan order.
List<StudentResult> studentResults(OmBatchSession s, {OmRoster? roster}) {
  return <StudentResult>[
    for (final ScannedSheet sheet in s.sheets)
      StudentResult(
        roll: sheet.roll.isEmpty ? '?' : sheet.roll,
        name: rosterNameFor(roster, sheet.roll),
        percent: percentScore(sheet, s.answerKey),
        unclearCount: sheet.unclearCount,
        inRoster: roster == null ||
            rollMatchKey(sheet.roll).isEmpty ||
            roster.hasRoll(rollMatchKey(sheet.roll)),
      ),
  ];
}

/// Top [count] graded students by percent. Ties go to the lower roll.
List<StudentResult> topStudents(List<StudentResult> rows, {int count = 5}) {
  final List<StudentResult> graded = <StudentResult>[
    for (final StudentResult r in rows)
      if (r.percent != null) r,
  ];
  graded.sort((StudentResult a, StudentResult b) {
    final int byScore = b.percent!.compareTo(a.percent!);
    return byScore != 0 ? byScore : a.roll.compareTo(b.roll);
  });
  return graded.length <= count ? graded : graded.sublist(0, count);
}

/// Roster students with no scanned sheet. Empty when no roster is linked.
List<RosterEntry> absentStudents(OmBatchSession s, OmRoster? roster) {
  if (roster == null) {
    return const <RosterEntry>[];
  }
  final Set<String> scanned = <String>{
    for (final ScannedSheet sheet in s.sheets) rollMatchKey(sheet.roll),
  }..remove('');
  return <RosterEntry>[
    for (final RosterEntry e in roster.entries)
      if (!scanned.contains(e.roll)) e,
  ];
}

/// Batch-level numbers for the stat card and the report.
final class BatchStats {
  const BatchStats({
    required this.scanned,
    required this.averagePercent,
    required this.highPercent,
    required this.lowPercent,
    required this.unclearSheets,
  });

  factory BatchStats.of(OmBatchSession s) {
    final List<int> scores = <int>[
      for (final ScannedSheet sheet in s.sheets)
        if (percentScore(sheet, s.answerKey) case final int p) p,
    ];
    if (scores.isEmpty) {
      return BatchStats(
        scanned: s.scanned,
        averagePercent: null,
        highPercent: null,
        lowPercent: null,
        unclearSheets: s.unclearSheetCount,
      );
    }
    int total = 0;
    int high = scores.first;
    int low = scores.first;
    for (final int p in scores) {
      total += p;
      if (p > high) {
        high = p;
      }
      if (p < low) {
        low = p;
      }
    }
    return BatchStats(
      scanned: s.scanned,
      averagePercent: (total / scores.length).round(),
      highPercent: high,
      lowPercent: low,
      unclearSheets: s.unclearSheetCount,
    );
  }

  final int scanned;
  final int? averagePercent;
  final int? highPercent;
  final int? lowPercent;
  final int unclearSheets;
}

/// Share of sheets that missed one question. A miss is any answer that is not
/// the key, so wrong, blank and unclear answers all count.
final class QuestionMiss {
  const QuestionMiss({
    required this.number,
    required this.missed,
    required this.total,
  });

  final int number;
  final int missed;
  final int total;

  int get percent => total == 0 ? 0 : (missed * 100 / total).round();

  /// Strictly more than half the sheets missed it.
  bool get overHalf => total > 0 && missed * 2 > total;
}

/// Miss rate per question, worst first. Ties keep question order, so every
/// question above 50% sits at the top of the list.
List<QuestionMiss> questionMissRates(OmBatchSession s) {
  if (!s.hasFullKey) {
    return const <QuestionMiss>[];
  }
  final List<QuestionMiss> rows = <QuestionMiss>[];
  for (int q = 0; q < s.questionCount; q++) {
    int missed = 0;
    for (final ScannedSheet sheet in s.sheets) {
      if (sheet.answers[q] != s.answerKey[q]) {
        missed++;
      }
    }
    rows.add(
      QuestionMiss(number: q + 1, missed: missed, total: s.sheets.length),
    );
  }
  rows.sort((QuestionMiss a, QuestionMiss b) {
    final int byMissed = b.missed.compareTo(a.missed);
    return byMissed != 0 ? byMissed : a.number.compareTo(b.number);
  });
  return rows;
}

String _percentText(int? value) => value == null ? '-' : '$value%';

/// Plain-text summary for WhatsApp. Ends with the optional full student list.
String buildWhatsAppReport(
  OmBatchSession s, {
  OmRoster? roster,
  bool includeAllStudents = false,
}) {
  final BatchStats stats = BatchStats.of(s);
  final List<StudentResult> rows = studentResults(s, roster: roster);
  final List<RosterEntry> absent = absentStudents(s, roster);
  final List<QuestionMiss> missed = <QuestionMiss>[
    for (final QuestionMiss m in questionMissRates(s))
      if (m.overHalf) m,
  ];
  final List<String> lines = <String>[
    '${s.title} (${s.questionCount}Q)',
    'Scanned: ${stats.scanned}',
    'Average: ${_percentText(stats.averagePercent)}',
    'High: ${_percentText(stats.highPercent)}  '
        'Low: ${_percentText(stats.lowPercent)}',
  ];
  if (roster != null) {
    lines.add('Absent: ${absent.length}');
  }
  if (stats.unclearSheets > 0) {
    lines.add('Needs review: ${stats.unclearSheets}');
  }

  final List<StudentResult> top = topStudents(rows);
  if (top.isNotEmpty) {
    lines.add('');
    lines.add('Top 5:');
    for (int i = 0; i < top.length; i++) {
      final StudentResult r = top[i];
      lines.add(
        '${i + 1}. ${r.label} (${r.roll}) - ${_percentText(r.percent)}',
      );
    }
  }

  if (missed.isNotEmpty) {
    lines.add('');
    lines.add('Questions over 50% wrong:');
    for (final QuestionMiss m in missed) {
      lines.add('Q${m.number} - ${m.percent}% missed');
    }
  }

  if (absent.isNotEmpty) {
    lines.add('');
    lines.add('Absent:');
    for (final RosterEntry e in absent) {
      lines.add('${e.name.isEmpty ? '' : '${e.name} '}(${e.roll})');
    }
  }

  if (includeAllStudents && rows.isNotEmpty) {
    final List<StudentResult> all = List<StudentResult>.of(rows)
      ..sort((StudentResult a, StudentResult b) => a.roll.compareTo(b.roll));
    lines.add('');
    lines.add('All students:');
    for (final StudentResult r in all) {
      lines.add('${r.label} (${r.roll}) - ${_percentText(r.percent)}');
    }
  }
  return lines.join('\n');
}
