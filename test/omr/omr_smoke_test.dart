import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/omr/omr_geometry.dart';
import 'package:pathdan/omr/omr_image.dart';
import 'package:pathdan/omr/omr_scanner.dart';
import 'package:pathdan/qr/td1_payload.dart';

import '../support/omr_test_renderer.dart';

/// Headless end-to-end OMR checks. Each test renders a synthetic pink
/// drop-out sheet, warps it into a perspective photo, rotates it, and scans it.
/// This is the `omr-smoke` gate in CI.

String _pattern(int n) {
  final List<String> out = List<String>.generate(
    n,
    (int q) => q % 7 == 3 ? '-' : 'ABCD'[q % 4],
  );
  return out.join();
}

const String _roll = '0012345678';
const int _setIndex = 1; // 'B'

OmrSheetResult _scan(String answers, int questionCount, {int rotateTurns = 0}) {
  final OmrGeometry geo = OmrGeometry.forQuestionCount(questionCount);
  final OmrImage page = renderBlankPage(
    geo,
    answers: answers,
    roll: _roll,
    setIndex: _setIndex,
  );
  final OmrImage photo = renderPhoto(page).rotatedQuarterTurns(rotateTurns);
  return scanSheet(photo, questionCount: questionCount);
}

void _expectFullRead(OmrSheetResult result, String expectedAnswers) {
  expect(result.status, OmrScanStatus.ok);
  expect(result.answers, expectedAnswers);
  expect(result.roll, _roll);
  expect(result.setLetter, 'B');
  expect(result.reviewCount, 0);
}

void main() {
  group('30Q two-column sheet', () {
    final String answers = _pattern(30);

    for (final int turns in <int>[0, 1, 2, 3]) {
      test('reads every answer at $turns quarter turn(s)', () {
        _expectFullRead(_scan(answers, 30, rotateTurns: turns), answers);
      });
    }
  });

  group('other supported counts', () {
    for (final int count in <int>[15, 25, 50, 100]) {
      test('${count}Q reads every answer upright', () {
        final String answers = _pattern(count);
        _expectFullRead(_scan(answers, count), answers);
      });
    }
  });

  group('count detection', () {
    test('a 15Q sheet is detected as 15 and raises no mismatch', () {
      final String answers = _pattern(15);
      final OmrImage page = renderBlankPage(
        OmrGeometry.forQuestionCount(15),
        answers: answers,
        roll: _roll,
        setIndex: _setIndex,
      );
      final OmrSheetResult result = scanSheet(
        renderPhoto(page),
        questionCount: 15,
      );
      expect(result.status, OmrScanStatus.ok);
      expect(result.detectedQuestionCount, 15);
      expect(result.countMismatch, isFalse);
    });

    test('a 25Q sheet is not mistaken for 15Q', () {
      final String answers = _pattern(25);
      final OmrImage page = renderBlankPage(
        OmrGeometry.forQuestionCount(25),
        answers: answers,
        roll: _roll,
        setIndex: _setIndex,
      );
      final OmrSheetResult result = scanSheet(
        renderPhoto(page),
        questionCount: 25,
      );
      expect(result.detectedQuestionCount, 25);
    });
  });

  test('bare paper with no marks is rejected, not graded as zeros', () {
    final OmrGeometry geo = OmrGeometry.forQuestionCount(30);
    final OmrImage page = renderBlankPage(geo, answers: '-' * 30);
    final OmrSheetResult result = scanSheet(
      renderPhoto(page),
      questionCount: 30,
    );
    expect(result.status, OmrScanStatus.bareSheet);
    expect(result.answers, isEmpty);
  });

  test('a 30Q sheet scanned as 25Q raises a count mismatch', () {
    final String answers = _pattern(30);
    final OmrImage page = renderBlankPage(
      OmrGeometry.forQuestionCount(30),
      answers: answers,
      roll: _roll,
      setIndex: _setIndex,
    );
    final OmrSheetResult result = scanSheet(
      renderPhoto(page),
      questionCount: 25,
    );
    expect(result.status, OmrScanStatus.ok);
    expect(result.detectedQuestionCount, 30);
    expect(result.countMismatch, isTrue);
  });

  test('a correctly selected count reports no mismatch', () {
    final OmrSheetResult result = _scan(_pattern(30), 30);
    expect(result.detectedQuestionCount, 30);
    expect(result.countMismatch, isFalse);
  });

  test('header QR decodes to the td1 payload when printed', () {
    const Td1Payload qr = Td1Payload(paperToken: 'Ab12_x-9', total: 30, set: 2);
    final String answers = _pattern(30);
    final OmrGeometry geo = OmrGeometry.forQuestionCount(30);
    final OmrImage page = renderBlankPage(
      geo,
      answers: answers,
      roll: _roll,
      setIndex: _setIndex,
      qr: qr,
    );
    final OmrSheetResult result = scanSheet(
      renderPhoto(page),
      questionCount: 30,
    );
    expect(result.status, OmrScanStatus.ok);
    expect(result.qrPayload, qr.encode());
    expect(result.answers, answers);
  });
}
