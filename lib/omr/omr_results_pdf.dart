import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

import '../roster/om_roster.dart';
import 'omr_batch.dart';
import 'omr_report.dart';

/// Results PDF for one sitting: header, stat line, one row per sheet, and the
/// question miss rates. Labels are English. Names use the PDF's built-in font.
Future<Uint8List> buildResultsPdf(
  OmBatchSession s, {
  OmRoster? roster,
}) async {
  final BatchStats stats = BatchStats.of(s);
  final List<StudentResult> rows = studentResults(s, roster: roster);
  final List<QuestionMiss> misses = questionMissRates(s);
  final pw.Document doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      build: (pw.Context context) => <pw.Widget>[
        pw.Text(
          s.title,
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          '${s.questionCount} questions  ·  ${stats.scanned} scanned  ·  '
          'Average ${stats.averagePercent ?? '-'}%  ·  '
          'Needs review ${stats.unclearSheets}',
        ),
        pw.SizedBox(height: 12),
        pw.TableHelper.fromTextArray(
          headers: <String>['Roll', 'Name', 'Score', 'Unclear'],
          data: <List<String>>[
            for (final StudentResult r in rows)
              <String>[
                r.roll,
                r.name,
                r.percent == null ? '-' : '${r.percent}%',
                '${r.unclearCount}',
              ],
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Text(
          'Question miss rate',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.TableHelper.fromTextArray(
          headers: <String>['Question', 'Missed', 'Miss rate'],
          data: <List<String>>[
            for (final QuestionMiss m in misses)
              <String>[
                'Q${m.number}',
                '${m.missed} of ${m.total}',
                '${m.percent}%',
              ],
          ],
        ),
      ],
    ),
  );
  return doc.save();
}
