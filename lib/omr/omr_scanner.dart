import 'dart:typed_data';

import 'omr_corners.dart';
import 'omr_geometry.dart';
import 'omr_grading.dart';
import 'omr_homography.dart';
import 'omr_image.dart';
import 'omr_masking.dart';
import 'omr_orientation.dart';
import 'omr_rectify.dart';
import 'omr_refine.dart';

/// Question counts the count detector can recognise.
const List<int> kSupportedQuestionCounts = <int>[25, 30, 50, 100];

enum OmrScanStatus { ok, sheetNotFound, orientationFailed, bareSheet }

/// Outcome of scanning one sheet.
///
/// answers: one char per question: 'A'..'D', '-' (blank), '?' (unclear).
/// roll:    composed digits ('?' unclear, leading '0' for leading blanks).
/// setLetter: 'A'..'D', '?' unclear, or '' when blank.
final class OmrSheetResult {
  const OmrSheetResult({
    required this.status,
    required this.questionCount,
    this.quarterTurns = 0,
    this.roll = '',
    this.setLetter = '',
    this.answers = '',
    this.reviewCount = 0,
    this.detectedQuestionCount,
    this.diagnostics = const <String, Object>{},
  });

  final OmrScanStatus status;
  final int questionCount;
  final int quarterTurns;
  final String roll;
  final String setLetter;
  final String answers;
  final int reviewCount;
  final int? detectedQuestionCount;
  final Map<String, Object> diagnostics;

  bool get countMismatch =>
      detectedQuestionCount != null && detectedQuestionCount != questionCount;
}

final class _Candidate {
  const _Candidate(this.turns, this.page, this.probe);

  final int turns;
  final OmrPageRaster page;
  final OrientationProbe probe;
}

/// Scans one photographed pink drop-out sheet.
///
/// Tries all four rotations, keeps the upright candidate that passes the
/// orientation probe with the widest gap, refines each question panel, then
/// grades. The sheet is graded at [questionCount]. If the sheet looks like a
/// different supported count, [OmrSheetResult.countMismatch] is set so the UI
/// can offer a one-tap rescan.
OmrSheetResult scanSheet(OmrImage photo, {required int questionCount}) {
  final OmrGeometry geo = OmrGeometry.forQuestionCount(questionCount);
  bool sawCorners = false;
  _Candidate? chosen;
  for (int turns = 0; turns < 4; turns++) {
    final OmrImage oriented = photo.rotatedQuarterTurns(turns);
    final List<OmrPoint>? corners = findCornerSquares(oriented);
    if (corners == null) {
      continue;
    }
    sawCorners = true;
    final OmrPageRaster page = rectifyToPage(
      photo: oriented,
      pageToPhoto: Homography.fromCorrespondences(OmrGeometry.pageCorners, corners),
    );
    final OrientationProbe probe = probeOrientation(page, geo);
    if (!probe.passes) {
      continue;
    }
    final _Candidate candidate = _Candidate(turns, page, probe);
    final _Candidate? current = chosen;
    if (current == null || candidate.probe.gap > current.probe.gap) {
      chosen = candidate;
    }
  }

  if (!sawCorners) {
    return OmrSheetResult(
      status: OmrScanStatus.sheetNotFound,
      questionCount: questionCount,
    );
  }
  final _Candidate? picked = chosen;
  if (picked == null) {
    return OmrSheetResult(
      status: OmrScanStatus.orientationFailed,
      questionCount: questionCount,
    );
  }

  final OmrPageRaster page = picked.page;
  final Map<String, Object> diagnostics = <String, Object>{
    'rot': picked.turns,
    'b': picked.probe.blankVar,
    'i': picked.probe.identityVar,
    'g': picked.probe.gap,
  };
  final int? detected = detectQuestionCount(page);
  final List<PanelShift> shifts = refinePanels(page, geo);
  diagnostics['panelShifts'] = shifts.map((PanelShift s) => '${s.dx},${s.dy}').join(' ');

  final Uint8List mask = bradleyRothDarkMask(page.red, page.width, page.height);

  final List<RowReading> rollCells = <RowReading>[];
  for (int column = 0; column < OmrGeometry.rollDigits; column++) {
    final List<double> ratios = <double>[
      for (int digit = 0; digit < 10; digit++)
        fillRatio(
          mask,
          page.width,
          page.height,
          geo.identityDigitX(column),
          geo.identityDigitY(digit),
          OmrGeometry.sampleRadius,
        ),
    ];
    rollCells.add(classifyRow(ratios));
  }

  final List<double> setRatios = <double>[
    for (int option = 0; option < OmrGeometry.setCount; option++)
      fillRatio(
        mask,
        page.width,
        page.height,
        geo.setOptionX(option),
        geo.setY,
        OmrGeometry.sampleRadius,
      ),
  ];
  final RowReading setReading = classifyRow(setRatios);

  final StringBuffer answers = StringBuffer();
  final List<RowReading> questions = <RowReading>[];
  for (int q = 0; q < questionCount; q++) {
    final int column = geo.slotColumn(q);
    final int row = geo.slotRow(q);
    final PanelShift shift = shifts[column];
    final List<double> ratios = <double>[
      for (int option = 0; option < OmrGeometry.optionCount; option++)
        fillRatio(
          mask,
          page.width,
          page.height,
          geo.optionX(column, option) + shift.dx,
          geo.rowY(row) + shift.dy,
          OmrGeometry.sampleRadius,
        ),
    ];
    final RowReading reading = classifyRow(ratios);
    questions.add(reading);
    answers.write(_answerChar(reading));
  }

  final String answerText = answers.toString();
  final String rollText = composeDigits(rollCells);
  final bool anyRoll = rollCells.any((RowReading c) => !c.blank);
  final bool anyAnswer = questions.any((RowReading c) => !c.blank);
  final bool anySet = !setReading.blank;
  if (!anyRoll && !anyAnswer && !anySet) {
    return OmrSheetResult(
      status: OmrScanStatus.bareSheet,
      questionCount: questionCount,
      quarterTurns: picked.turns,
      detectedQuestionCount: detected,
      diagnostics: diagnostics,
    );
  }

  final int reviewCount =
      '?'.allMatches(answerText).length +
      '?'.allMatches(rollText).length +
      (setReading.needsReview ? 1 : 0);

  return OmrSheetResult(
    status: OmrScanStatus.ok,
    questionCount: questionCount,
    quarterTurns: picked.turns,
    roll: rollText,
    setLetter: _setChar(setReading),
    answers: answerText,
    reviewCount: reviewCount,
    detectedQuestionCount: detected,
    diagnostics: diagnostics,
  );
}

/// Picks the largest supported count whose last printed row shows pink rings.
/// Returns null when no supported count matches.
int? detectQuestionCount(OmrPageRaster page) {
  int? best;
  for (final int count in kSupportedQuestionCounts) {
    if (_hasBottomRow(page, OmrGeometry.forQuestionCount(count))) {
      best = count;
    }
  }
  return best;
}

bool _hasBottomRow(OmrPageRaster page, OmrGeometry geo) {
  int present = 0;
  int total = 0;
  for (int column = 0; column < geo.columns; column++) {
    final int rows = geo.questionsInColumn(column);
    if (rows <= 0) {
      continue;
    }
    final int lastRow = rows - 1;
    for (int option = 0; option < OmrGeometry.optionCount; option++) {
      total++;
      final double r = ringPresence(
        page.green,
        page.width,
        page.height,
        geo.optionX(column, option),
        geo.rowY(lastRow),
      );
      if (r >= 0.35) {
        present++;
      }
    }
  }
  return total > 0 && present >= total * 0.75;
}

String _answerChar(RowReading reading) {
  if (reading.needsReview) {
    return '?';
  }
  if (reading.blank) {
    return '-';
  }
  final int? index = reading.answer;
  if (index == null) {
    return '?';
  }
  return String.fromCharCode(0x41 + index);
}

String _setChar(RowReading reading) {
  if (reading.blank) {
    return '';
  }
  final int? index = reading.answer;
  if (reading.needsReview || index == null) {
    return '?';
  }
  return String.fromCharCode(0x41 + index);
}
