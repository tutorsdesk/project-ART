import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/translate.dart';
import 'paper_document.dart';
import 'paper_fonts.dart';
import 'paper_labels.dart';

/// Builds an A4 PDF of [doc] with the same header and numbering as the
/// editor preview. Text uses the bundled Noto Serif Bengali faces, so
/// Bengali titles and questions embed correctly. [language] picks the
/// labels: 'en' keeps English, 'bn' writes section titles and metadata in
/// Bangla.
Future<Uint8List> buildPaperPdf(
  PaperDocument doc, {
  String language = kLangEnglish,
}) async {
  String t(String english) => translateFor(english, language);
  final String yearLabel = t('Year');
  final String timeLabel = t('Time');
  final String marksLabel = t('Full Marks');
  final String timeText = localizedTimeLimit(doc.timeLimitMinutes, language);
  final String blankLabel = t('(empty question)');
  final PaperFonts fonts = await loadPaperFonts();
  final double base = doc.fontSize.toDouble();
  final pw.TextStyle body = pw.TextStyle(font: fonts.regular, fontSize: base);
  final pw.TextStyle heading = pw.TextStyle(
    font: fonts.bold,
    fontSize: base + 2,
  );
  final List<pw.Widget> widgets = <pw.Widget>[
    pw.Center(
      child: pw.Text(
        doc.title,
        style: pw.TextStyle(font: fonts.bold, fontSize: base + 6),
      ),
    ),
    pw.SizedBox(height: 4),
    pw.Center(
      child: pw.Text('${doc.subject} · $yearLabel ${doc.year}', style: body),
    ),
    pw.SizedBox(height: 4),
    pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: <pw.Widget>[
        pw.Text('$timeLabel: $timeText', style: body),
        pw.Text('$marksLabel: ${doc.totalMarks}', style: body),
      ],
    ),
    pw.Divider(),
  ];
  QuestionKind? section;
  for (int i = 0; i < doc.questions.length; i++) {
    final PaperQuestion q = doc.questions[i];
    if (q.kind != section) {
      section = q.kind;
      widgets.add(pw.SizedBox(height: 8));
      widgets.add(pw.Text(t(sectionTitleOf(q.kind)), style: heading));
    }
    widgets.add(pw.SizedBox(height: 6));
    widgets.add(
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Expanded(
            child: pw.Text(
              '${i + 1}. ${q.isBlank ? blankLabel : q.text}',
              style: body,
            ),
          ),
          pw.Text('[${q.marks}]', style: body),
        ],
      ),
    );
    if (q.kind == QuestionKind.mcq && q.options.isNotEmpty) {
      final List<pw.Widget> options = <pw.Widget>[
        for (int o = 0; o < q.options.length; o++)
          pw.Text('${optionLetter(o)}. ${q.options[o]}', style: body),
      ];
      widgets.add(
        doc.optionsInRow
            ? pw.Padding(
                padding: const pw.EdgeInsets.only(left: 16, top: 2),
                child: pw.Wrap(spacing: 18, children: options),
              )
            : pw.Padding(
                padding: const pw.EdgeInsets.only(left: 16, top: 2),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: options,
                ),
              ),
      );
    }
  }
  final pw.Document pdf = pw.Document();
  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (pw.Context context) => widgets,
    ),
  );
  return pdf.save();
}
