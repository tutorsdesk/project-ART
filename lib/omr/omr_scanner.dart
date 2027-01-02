import 'omr_corners.dart';
import 'omr_geometry.dart';
import 'omr_grading.dart';
import 'omr_homography.dart';
import 'omr_image.dart';
import 'omr_masking.dart';
import 'omr_orientation.dart';
import 'omr_qr_zone.dart';
import 'omr_rectify.dart';
import 'omr_refine.dart';

/// Question counts the count detector can recognise.
const List<int> kSupportedQuestionCounts = <int>[15, 25, 30, 50, 100];

enum OmrScanStatus {
  ok,
  decodeFailed,
  sheetNotFound,
  orientationFailed,
  bareSheet,
}

/// Outcome of scanning one sheet.
///
/// answers:    one char per question: 'A'..'D', '-' (blank), '?' (unclear).
/// roll:       composed digits ('?' unclear, leading '0' for leading blanks).
/// setLetter:  'A'..'D', '?' unclear, or '' when blank.
/// qrPayload:  canonical td1 payload when the header QR decoded, else null.
final class OmrSheetResult {
  const OmrSheetResult({
    required this.status,
    required this.questionCount,
    this.quarterTurns = 0,
    this.roll = '',
    this.registration = '',
    this.subjectCode = '',
    this.setLetter = '',
    this.answers = '',
    this.reviewCount = 0,
    this.detectedQuestionCount,
    this.qrPayload,
    this.diagnostics = const <String, Object>{},
  });

  final OmrScanStatus status;
  final int questionCount;
  final int quarterTurns;
  final String roll;
  final String registration;
  final String subjectCode;
  final String setLetter;
  final String answers;
  final int reviewCount;
  final int? detectedQuestionCount;
  final String? qrPayload;
  final Map<String, Object> diagnostics;

  bool get countMismatch =>
      detectedQuestionCount != null && detectedQuestionCount != questionCount;
}

final class _Candidate {
  const _Candidate({
    required this.turns,
    required this.oriented,
    required this.pageToPhoto,
    required this.probe,
  });

  final int turns;
  final OmrImage oriented;
  final Homography pageToPhoto;
  final OrientationProbe probe;
}

/// Scans one photographed pink drop-out sheet.
///
/// Tries all four rotations and probes each cheaply. The upright candidate
/// with the widest probe gap is warped once, refined per panel, and graded.
/// Grading uses [questionCount]. If the sheet looks like another supported
/// count, [OmrSheetResult.countMismatch] is set so the UI can offer a rescan.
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
    final Homography pageToPhoto =
        Homography.fromCorrespondences(OmrGeometry.pageCorners, corners);
    final OrientationProbe probe =
        probeOrientation(photoRedSampler(oriented, pageToPhoto), geo);
    if (!probe.passes) {
      continue;
    }
    final _Candidate candidate = _Candidate(
      turns: turns,
      oriented: oriented,
      pageToPhoto: pageToPhoto,
      probe: probe,
    );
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

  final OmrPageRaster page = rectifyToPage(
    photo: picked.oriented,
    pageToPhoto: picked.pageToPhoto,
  );
  final Map<String, Object> diagnostics = <String, Object>{
    'rot': picked.turns,
    'b': picked.probe.blankVar,
    'i': picked.probe.identityVar,
    'g': picked.probe.gap,
  };
  final int? detected = detectQuestionCount(page);
  final List<OmrBubbleGrid> grids = geo.allGrids;
  final List<PanelShift> shifts = refinePanels(page, grids);
  diagnostics['panelShifts'] =
      shifts.map((PanelShift s) => '${s.dx},${s.dy}').join(' ');

  final OmrDarkMask mask = OmrDarkMask(page.red, page.width, page.height);
  final List<List<RowReading>> readings = <List<RowReading>>[];
  for (int g = 0; g < grids.length; g++) {
    final OmrBubbleGrid grid = grids[g];
    final PanelShift shift = shifts[g];
    final List<RowReading> cells = <RowReading>[];
    for (int cell = 0; cell < grid.cells; cell++) {
      final List<double> ratios = <double>[
        for (int choice = 0; choice < grid.choices; choice++)
          fillRatio(
            mask,
            grid.centerX(cell, choice) + shift.dx,
            grid.centerY(cell, choice) + shift.dy,
            OmrGeometry.sampleRadius,
          ),
      ];
      cells.add(classifyRow(ratios));
    }
    readings.add(cells);
  }

  // Grid order is fixed by OmrGeometry: roll, registration, subject, set, then
  // question columns.
  final List<RowReading> roll = readings[0];
  final List<RowReading> registration = readings[1];
  final List<RowReading> subject = readings[2];
  final List<RowReading> setCells = readings[3];
  final List<RowReading> questions = <RowReading>[
    for (int g = 4; g < readings.length; g++) ...readings[g],
  ];

  final bool anyMark = readings.any(
    (List<RowReading> cells) => cells.any((RowReading c) => !c.blank),
  );
  if (!anyMark) {
    return OmrSheetResult(
      status: OmrScanStatus.bareSheet,
      questionCount: questionCount,
      quarterTurns: picked.turns,
      detectedQuestionCount: detected,
      diagnostics: diagnostics,
    );
  }

  final StringBuffer answers = StringBuffer();
  for (final RowReading reading in questions) {
    answers.write(_answerChar(reading));
  }
  final String answerText = answers.toString();
  final String rollText = composeDigits(roll);
  final String registrationText = composeDigits(registration);
  final String subjectText = composeDigits(subject);
  final String setText = setCells.isEmpty ? '' : _setChar(setCells.first);

  final int reviewCount = _countUnclear(answerText) +
      _countUnclear(rollText) +
      _countUnclear(registrationText) +
      _countUnclear(subjectText) +
      (setText == '?' ? 1 : 0);

  return OmrSheetResult(
    status: OmrScanStatus.ok,
    questionCount: questionCount,
    quarterTurns: picked.turns,
    roll: rollText,
    registration: registrationText,
    subjectCode: subjectText,
    setLetter: setText,
    answers: answerText,
    reviewCount: reviewCount,
    detectedQuestionCount: detected,
    qrPayload: readQrZone(page),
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
  for (final OmrBubbleGrid grid in geo.questionGrids) {
    if (grid.cells <= 0) {
      continue;
    }
    final int lastRow = grid.cells - 1;
    for (int option = 0; option < OmrGeometry.optionCount; option++) {
      total++;
      final double r = ringPresence(
        page.green,
        page.width,
        page.height,
        grid.centerX(lastRow, option),
        grid.centerY(lastRow, option),
      );
      if (r >= 0.35) {
        present++;
      }
    }
  }
  return total > 0 && present >= total * 0.75;
}

int _countUnclear(String text) => RegExp(r'\?').allMatches(text).length;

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
