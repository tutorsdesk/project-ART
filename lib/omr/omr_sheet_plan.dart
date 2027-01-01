import '../qr/qr_codec.dart';
import '../qr/td1_payload.dart';
import 'omr_geometry.dart';
import 'omr_homography.dart';
import 'omr_qr_zone.dart';
import 'omr_rectify.dart';

/// Role of a filled rectangle on the sheet. Only some roles may be black.
enum OmrRectRole {
  /// Solid registration square. Must stay black for corner detection.
  corner,

  /// Black signature rule. The orientation probe samples it.
  footerRule,

  /// One dark module of the optional td1 QR code.
  qrModule,

  /// Pink guide rule (headers and column separators).
  guide,
}

/// Bubble ring centred on a grid point, drawn in pink drop-out ink.
final class OmrRingPrim {
  const OmrRingPrim({required this.cx, required this.cy});

  final int cx;
  final int cy;
}

/// Filled rectangle, inclusive page-pixel bounds.
final class OmrRectPrim {
  const OmrRectPrim({
    required this.role,
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
  });

  final OmrRectRole role;
  final int x0;
  final int y0;
  final int x1;
  final int y1;

  /// Black only for the roles the scanner needs. Everything else is pink.
  bool get isBlack => role != OmrRectRole.guide;
}

/// Pink printed text. [size] is the font size in page pixels.
final class OmrTextPrim {
  const OmrTextPrim({
    required this.x,
    required this.y,
    required this.text,
    required this.size,
  });

  final int x;
  final int y;
  final String text;
  final int size;
}

/// Everything needed to print a blank sheet. Built only from [OmrGeometry].
final class OmrSheetPlan {
  const OmrSheetPlan({
    required this.questionCount,
    required this.rings,
    required this.rects,
    required this.texts,
  });

  final int questionCount;
  final List<OmrRingPrim> rings;
  final List<OmrRectPrim> rects;
  final List<OmrTextPrim> texts;

  int countRole(OmrRectRole role) =>
      rects.where((OmrRectPrim r) => r.role == role).length;
}

/// Pink-ink stroke width of a bubble ring, in page pixels.
const int kRingStrokePx = 3;

/// Builds the pink/red drop-out blank sheet for [questionCount] questions.
///
/// [includeQr] adds the td1 QR (`td1:<paperToken>:<questionCount>:<set>`) in
/// the header zone. It is off by default, and the token is then not needed.
OmrSheetPlan buildOmrSheetPlan(
  int questionCount, {
  bool includeQr = false,
  String? paperToken,
  int set = 1,
}) {
  final OmrGeometry geo = OmrGeometry.forQuestionCount(questionCount);
  final List<OmrRingPrim> rings = <OmrRingPrim>[];
  for (final OmrBubbleGrid grid in geo.allGrids) {
    for (int cell = 0; cell < grid.cells; cell++) {
      for (int choice = 0; choice < grid.choices; choice++) {
        rings.add(
          OmrRingPrim(
            cx: grid.centerX(cell, choice),
            cy: grid.centerY(cell, choice),
          ),
        );
      }
    }
  }

  final List<OmrRectPrim> rects = <OmrRectPrim>[
    for (final OmrPoint c in OmrGeometry.pageCorners)
      OmrRectPrim(
        role: OmrRectRole.corner,
        x0: c.x.round() - OmrGeometry.cornerHalf,
        y0: c.y.round() - OmrGeometry.cornerHalf,
        x1: c.x.round() + OmrGeometry.cornerHalf - 1,
        y1: c.y.round() + OmrGeometry.cornerHalf - 1,
      ),
    OmrRectPrim(
      role: OmrRectRole.footerRule,
      x0: OmrGeometry.footerX0,
      y0: OmrGeometry.footerLineY - 1,
      x1: OmrGeometry.footerX1,
      y1: OmrGeometry.footerLineY + 1,
    ),
    // Header rules: one above the identity band, one above the question area.
    OmrRectPrim(
      role: OmrRectRole.guide,
      x0: OmrGeometry.marginX,
      y0: OmrGeometry.identityTop - 40,
      x1: OmrGeometry.pageWidth - OmrGeometry.marginX,
      y1: OmrGeometry.identityTop - 39,
    ),
    OmrRectPrim(
      role: OmrRectRole.guide,
      x0: OmrGeometry.marginX,
      y0: OmrGeometry.questionTop - 40,
      x1: OmrGeometry.pageWidth - OmrGeometry.marginX,
      y1: OmrGeometry.questionTop - 39,
    ),
    // Column separators between question blocks.
    for (int c = 1; c < geo.columns; c++)
      OmrRectPrim(
        role: OmrRectRole.guide,
        x0: geo.columnX(c) - 10,
        y0: OmrGeometry.questionTop - 40,
        x1: geo.columnX(c) - 9,
        y1: geo.rowY(geo.rowsPerColumn - 1) + 20,
      ),
  ];

  final List<OmrTextPrim> texts = <OmrTextPrim>[
    const OmrTextPrim(x: 160, y: 100, text: 'Blank OMR Sheet', size: 60),
    OmrTextPrim(
      x: 160,
      y: 180,
      text: '$questionCount Questions',
      size: 36,
    ),
    const OmrTextPrim(
      x: OmrGeometry.rollX0,
      y: OmrGeometry.identityTop - 80,
      text: 'Roll',
      size: 30,
    ),
    const OmrTextPrim(
      x: OmrGeometry.registrationX0,
      y: OmrGeometry.identityTop - 80,
      text: 'Registration',
      size: 30,
    ),
    const OmrTextPrim(
      x: OmrGeometry.subjectX0,
      y: OmrGeometry.identityTop - 80,
      text: 'Subject',
      size: 30,
    ),
    const OmrTextPrim(
      x: OmrGeometry.setX0 - 90,
      y: OmrGeometry.setY - 12,
      text: 'Set',
      size: 30,
    ),
    for (int d = 0; d < OmrGeometry.digitChoices; d++)
      OmrTextPrim(
        x: OmrGeometry.rollX0 - 40,
        y: geo.identityDigitY(d) - 12,
        text: '$d',
        size: 24,
      ),
    for (int k = 0; k < OmrGeometry.setCount; k++)
      OmrTextPrim(
        x: geo.setOptionX(k) - 8,
        y: OmrGeometry.setY - 50,
        text: String.fromCharCode(0x41 + k),
        size: 24,
      ),
    for (int c = 0; c < geo.columns; c++) ...<OmrTextPrim>[
      for (int k = 0; k < OmrGeometry.optionCount; k++)
        OmrTextPrim(
          x: geo.optionX(c, k) - 8,
          y: OmrGeometry.questionTop - 80,
          text: String.fromCharCode(0x41 + k),
          size: 24,
        ),
      for (int r = 0; r < geo.questionsInColumn(c); r++)
        OmrTextPrim(
          x: geo.columnX(c) + 14,
          y: geo.rowY(r) - 12,
          text: '${c * geo.rowsPerColumn + r + 1}',
          size: 24,
        ),
    ],
  ];

  if (includeQr) {
    if (paperToken == null) {
      throw ArgumentError.value(
        paperToken,
        'paperToken',
        'required when includeQr is true',
      );
    }
    if (set < 1 || set > OmrGeometry.setCount) {
      throw RangeError.range(set, 1, OmrGeometry.setCount, 'set');
    }
    final QrMatrix matrix = encodeTd1(
      Td1Payload(paperToken: paperToken, total: questionCount, set: set),
    );
    for (final OmrRect r in qrZoneDarkRects(matrix)) {
      rects.add(
        OmrRectPrim(
          role: OmrRectRole.qrModule,
          x0: r.x0,
          y0: r.y0,
          x1: r.x1,
          y1: r.y1,
        ),
      );
    }
  }

  return OmrSheetPlan(
    questionCount: questionCount,
    rings: rings,
    rects: rects,
    texts: texts,
  );
}
