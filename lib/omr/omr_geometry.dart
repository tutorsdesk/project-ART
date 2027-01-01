import 'dart:math' as math;

import 'omr_homography.dart';

/// Single source of truth for every A4 @ 200 dpi coordinate (1654 x 2339 px)
/// on the pink/red drop-out OMR template. Used by the sheet renderer and by
/// the scanner. There is deliberately no black-and-white sheet mode.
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
  static const int rollDigits = 10;
  static const int setCount = 4;

  /// Pink bubble ring centre radius and stroke (ring stroke = 13..15 px).
  static const int bubbleRadius = 14;

  /// Radius of a filled (black) answer mark.
  static const int markRadius = 12;

  /// Radius of the disk sampled when grading one bubble.
  static const int sampleRadius = 9;

  /// Radius of the disks used by the orientation probe (a 32 px disk).
  static const int probeRadius = 16;

  static const int marginX = 120;
  static const int questionTop = 890;
  static const int rowPitch = 50;
  static const int setBottom = 2110;

  static const int identityTop = 440;
  static const int digitPitch = 32;
  static const int rollX0 = 160;
  static const int rollPitch = 72;
  static const int setX0 = 1000;
  static const int setPitch = 90;

  static const int footerLineY = 2140;
  static const int footerX0 = 300;
  static const int footerX1 = 1350;

  /// Optional QR zone (top-right header). Encoded only when QR is enabled.
  static const int qrLeft = 1274;
  static const int qrTop = 150;
  static const int qrSize = 200;

  /// Corner square centres in page pixels: TL, TR, BR, BL. Each square is
  /// 60 px wide, centred 90 px from the page edges.
  static const List<OmrPoint> pageCorners = <OmrPoint>[
    OmrPoint(90, 90),
    OmrPoint(1564, 90),
    OmrPoint(1564, 2249),
    OmrPoint(90, 2249),
  ];

  static const int cornerHalf = 30;

  final int questionCount;
  final int columns;
  final int rowsPerColumn;

  int get columnWidth => (pageWidth - 2 * marginX) ~/ columns;

  int columnX(int column) => marginX + column * columnWidth;

  int get questionWidth => columnWidth - 20;

  int get optionSpacing => math.min(110, (columnWidth - 140) ~/ 3);

  int optionX(int column, int option) => columnX(column) + 70 + option * optionSpacing;

  int rowY(int row) => questionTop + row * rowPitch;

  int slotColumn(int question) => question ~/ rowsPerColumn;

  int slotRow(int question) => question % rowsPerColumn;

  /// Number of questions printed in [column] (the last column may be short).
  int questionsInColumn(int column) {
    final int remaining = questionCount - column * rowsPerColumn;
    return math.max(0, math.min(rowsPerColumn, remaining));
  }

  int identityDigitX(int column) => rollX0 + column * rollPitch;

  int identityDigitY(int digit) => identityTop + digit * digitPitch;

  int setOptionX(int option) => setX0 + option * setPitch;

  int get setY => identityTop;
}
