import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'omr_geometry.dart';
import 'omr_sheet_plan.dart';

/// Pink drop-out ink. Its red channel is high, so the scanner treats it as
/// paper, while its green channel is low enough to read the bubble rings.
final PdfColor kDropOutPink = PdfColor.fromHex('#F07A9A');

/// Generates the pink/red drop-out "Blank OMR Sheet" as A4 PDF bytes.
///
/// The layout comes from [buildOmrSheetPlan], which reads [OmrGeometry].
/// There is no black-and-white mode. Black ink is limited to the registration
/// squares, the footer rule, and the QR modules when [includeQr] is true.
Future<Uint8List> generateBlankOmrSheetPdf({
  required int questionCount,
  bool includeQr = false,
  String? paperToken,
  int set = 1,
}) async {
  final OmrSheetPlan plan = buildOmrSheetPlan(
    questionCount,
    includeQr: includeQr,
    paperToken: paperToken,
    set: set,
  );
  const PdfPageFormat format = PdfPageFormat.a4;
  final double s = format.width / OmrGeometry.pageWidth;
  const PdfColor black = PdfColors.black;

  final List<pw.Widget> children = <pw.Widget>[
    for (final OmrRingPrim ring in plan.rings)
      pw.Positioned(
        left: (ring.cx - OmrGeometry.bubbleRadius) * s,
        top: (ring.cy - OmrGeometry.bubbleRadius) * s,
        child: pw.Container(
          width: 2 * OmrGeometry.bubbleRadius * s,
          height: 2 * OmrGeometry.bubbleRadius * s,
          decoration: pw.BoxDecoration(
            shape: pw.BoxShape.circle,
            border: pw.Border.all(
              color: kDropOutPink,
              width: kRingStrokePx * s,
            ),
          ),
        ),
      ),
    for (final OmrRectPrim rect in plan.rects)
      pw.Positioned(
        left: rect.x0 * s,
        top: rect.y0 * s,
        child: pw.Container(
          width: (rect.x1 - rect.x0 + 1) * s,
          height: (rect.y1 - rect.y0 + 1) * s,
          color: rect.isBlack ? black : kDropOutPink,
        ),
      ),
    for (final OmrTextPrim text in plan.texts)
      pw.Positioned(
        left: text.x * s,
        top: text.y * s,
        child: pw.Text(
          text.text,
          style: pw.TextStyle(
            fontSize: text.size * s,
            color: kDropOutPink,
          ),
        ),
      ),
  ];

  final pw.Document doc = pw.Document();
  doc.addPage(
    pw.Page(
      pageFormat: format,
      margin: pw.EdgeInsets.zero,
      build: (pw.Context context) => pw.SizedBox(
        width: format.width,
        height: format.height,
        child: pw.Stack(children: children),
      ),
    ),
  );
  return doc.save();
}
