import 'dart:math' as math;

import 'omr_homography.dart';

/// Printed panel a bubble grid belongs to.
enum OmrPanelKind { roll, registration, subjectCode, setCode, question }

/// A rectangular array of bubbles. A *cell* is one printed row or column of
/// choices (one roll digit position, one question, or the set). A *choice* is
/// one bubble inside a cell (a digit 0-9 or an option A-D).
final class OmrBubbleGrid {
  const OmrBubbleGrid({
    required this.kind,
    required this.index,
    required this.cells,
    required this.choices,
    required this.originX,
    required this.originY,
    required this.cellDx,
    required this.cellDy,
    required this.choiceDx,
    required this.choiceDy,
  });

  final OmrPanelKind kind;

  /// Panel-specific index: the question column for question grids, else 0.
  final int index;
  final int cells;
  final int choices;
  final int originX;
  final int originY;
  final int cellDx;
  final int cellDy;
  final int choiceDx;
  final int choiceDy;

  int centerX(int cell, int choice) =>
      originX + cell * cellDx + choice * choiceDx;

  int centerY(int cell, int choice) =>
      originY + cell * cellDy + choice * choiceDy;
}

/// Single source of truth for every A4 @ 200 dpi coordinate (1654 x 2339 px)
/// on the pink/red drop-out OMR template. Used by the sheet renderer, the PDF
/// generator, and the scanner. There is deliberately no black-and-white mode.
final class OmrGeometry {
  factory OmrGeometry.forQuestionCount(int questionCount) {
    if (questionCount < 1 || questionCount > maxQuestions) {
      throw RangeError.range(questionCount, 1, maxQuestions, 'questionCount');
    }
    final int columns = questionCount <= 50 ? 2 : 4;
    final int rows = (questionCount + columns - 1) ~/ columns;
    return OmrGeometry._(questionCount, columns, rows);
  }

  const OmrGeometry._(this.questionCount, this.columns, this.rowsPerColumn);

  static const int pageWidth = 1654;
  static const int pageHeight = 2339;
  static const int maxQuestions = 100;
  static const int optionCount = 4;
  static const int digitChoices = 10;
  static const int rollDigits = 10;
  static const int registrationDigits = 8;
  static const int subjectDigits = 3;
  static const int setCount = 4;

  /// Pink bubble ring centre radius (ring stroke = 13..15 px).
  static const int bubbleRadius = 14;

  /// Radius of a filled (black) answer mark.
  static const int markRadius = 12;

  /// Radius of the disk sampled when grading one bubble.
  static const int sampleRadius = 9;

  /// Radius of the disks used by the orientation probe (32 px disks).
  static const int probeRadius = 16;

  /// Corner square centres (TL, TR, BR, BL) in page pixels; squares are 60 px.
  static const int cornerHalf = 30;
  static const List<OmrPoint> pageCorners = <OmrPoint>[
    OmrPoint(90, 90),
    OmrPoint(1564, 90),
    OmrPoint(1564, 2249),
    OmrPoint(90, 2249),
  ];

  static const int marginX = 120;
  static const int optionInset = 70;
  static const int questionTop = 890;
  static const int rowPitch = 50;
  static const int setBottom = 2110;

  /// Identity band: roll, registration and subject code (10 choices per cell).
  static const int identityTop = 440;
  static const int digitPitch = 32;
  static const int rollX0 = 160;
  static const int rollPitch = 60;
  static const int registrationX0 = 760;
  static const int registrationPitch = 52;
  static const int subjectX0 = 1170;
  static const int subjectPitch = 52;

  /// Set code: one horizontal row of four bubbles below the identity band.
  static const int setY = 790;
  static const int setX0 = 1170;
  static const int setPitch = 52;

  static const int footerLineY = 2140;
  static const int footerX0 = 300;
  static const int footerX1 = 1350;

  /// Optional QR zone in the top-right header. Encoded only when QR is on.
  static const int qrLeft = 1274;
  static const int qrTop = 150;
  static const int qrSize = 200;
  static const int qrQuietModules = 4;

  final int questionCount;
  final int columns;
  final int rowsPerColumn;

  int get columnWidth => (pageWidth - 2 * marginX) ~/ columns;

  int columnX(int column) => marginX + column * columnWidth;

  /// Page x of option [option] (0..3) in question column [column].
  int optionX(int column, int option) =>
      columnX(column) + optionInset + option * optionSpacing;

  /// Page x of roll digit column [column] (0..9); digits run down each column.
  int identityDigitX(int column) => rollX0 + column * rollPitch;

  /// Page y of digit value [digit] (0..9) within the identity band.
  int identityDigitY(int digit) => identityTop + digit * digitPitch;

  /// Page x of set option [option] (0..3).
  int setOptionX(int option) => setX0 + option * setPitch;

  int get optionSpacing => math.min(110, (columnWidth - 140) ~/ 3);

  int rowY(int row) => questionTop + row * rowPitch;

  int slotColumn(int question) => question ~/ rowsPerColumn;

  int slotRow(int question) => question % rowsPerColumn;

  /// Number of questions printed in [column] (the last column may be short).
  int questionsInColumn(int column) {
    final int remaining = questionCount - column * rowsPerColumn;
    return math.max(0, math.min(rowsPerColumn, remaining));
  }

  /// Question grids, one per column. Cells are rows, choices are options A-D.
  List<OmrBubbleGrid> get questionGrids {
    final List<OmrBubbleGrid> grids = <OmrBubbleGrid>[];
    for (int column = 0; column < columns; column++) {
      grids.add(
        OmrBubbleGrid(
          kind: OmrPanelKind.question,
          index: column,
          cells: questionsInColumn(column),
          choices: optionCount,
          originX: columnX(column) + optionInset,
          originY: questionTop,
          cellDx: 0,
          cellDy: rowPitch,
          choiceDx: optionSpacing,
          choiceDy: 0,
        ),
      );
    }
    return grids;
  }

  /// Identity grids in fixed order: roll, registration, subject code, set.
  List<OmrBubbleGrid> get identityGrids {
    return const <OmrBubbleGrid>[
      OmrBubbleGrid(
        kind: OmrPanelKind.roll,
        index: 0,
        cells: rollDigits,
        choices: digitChoices,
        originX: rollX0,
        originY: identityTop,
        cellDx: rollPitch,
        cellDy: 0,
        choiceDx: 0,
        choiceDy: digitPitch,
      ),
      OmrBubbleGrid(
        kind: OmrPanelKind.registration,
        index: 0,
        cells: registrationDigits,
        choices: digitChoices,
        originX: registrationX0,
        originY: identityTop,
        cellDx: registrationPitch,
        cellDy: 0,
        choiceDx: 0,
        choiceDy: digitPitch,
      ),
      OmrBubbleGrid(
        kind: OmrPanelKind.subjectCode,
        index: 0,
        cells: subjectDigits,
        choices: digitChoices,
        originX: subjectX0,
        originY: identityTop,
        cellDx: subjectPitch,
        cellDy: 0,
        choiceDx: 0,
        choiceDy: digitPitch,
      ),
      OmrBubbleGrid(
        kind: OmrPanelKind.setCode,
        index: 0,
        cells: 1,
        choices: setCount,
        originX: setX0,
        originY: setY,
        cellDx: 0,
        cellDy: 0,
        choiceDx: setPitch,
        choiceDy: 0,
      ),
    ];
  }

  /// Every grid on the sheet: identity grids first, then question grids.
  List<OmrBubbleGrid> get allGrids {
    return <OmrBubbleGrid>[
      ...identityGrids,
      ...questionGrids,
    ];
  }

  /// Pixel size of one QR module for a symbol of [modules] x [modules].
  static int qrModulePx(int modules) =>
      qrSize ~/ (modules + 2 * qrQuietModules);

  static int qrOriginX(int modules) {
    final int px = qrModulePx(modules);
    return qrLeft +
        (qrSize - (modules + 2 * qrQuietModules) * px) ~/ 2 +
        qrQuietModules * px;
  }

  static int qrOriginY(int modules) {
    final int px = qrModulePx(modules);
    return qrTop +
        (qrSize - (modules + 2 * qrQuietModules) * px) ~/ 2 +
        qrQuietModules * px;
  }
}
