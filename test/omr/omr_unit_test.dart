import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/omr/omr_geometry.dart';
import 'package:pathdan/omr/omr_grading.dart';
import 'package:pathdan/omr/omr_homography.dart';

void main() {
  group('OmrGeometry', () {
    for (final int count in <int>[15, 25, 30, 50, 100]) {
      test('${count}Q: options sit inside their column, above setBottom', () {
        final OmrGeometry geo = OmrGeometry.forQuestionCount(count);
        for (int column = 0; column < geo.columns; column++) {
          final int left = geo.columnX(column);
          final int right = left + geo.columnWidth;
          for (int option = 0; option < OmrGeometry.optionCount; option++) {
            final int x = geo.optionX(column, option);
            expect(x - OmrGeometry.bubbleRadius, greaterThanOrEqualTo(left));
            expect(x + OmrGeometry.bubbleRadius, lessThan(right));
          }
        }
        final int lastRow = geo.rowY(geo.rowsPerColumn - 1);
        expect(lastRow, lessThan(OmrGeometry.setBottom));
        expect(OmrGeometry.footerLineY, greaterThan(OmrGeometry.setBottom));
      });

      test('${count}Q: columns hold exactly $count questions', () {
        final OmrGeometry geo = OmrGeometry.forQuestionCount(count);
        int total = 0;
        for (int column = 0; column < geo.columns; column++) {
          total += geo.questionsInColumn(column);
        }
        expect(total, count);
      });
    }

    test('rejects out-of-range question counts', () {
      expect(() => OmrGeometry.forQuestionCount(0), throwsRangeError);
      expect(() => OmrGeometry.forQuestionCount(101), throwsRangeError);
    });
  });

  group('Homography', () {
    test('maps a perspective quad and inverts back', () {
      const List<OmrPoint> src = <OmrPoint>[
        OmrPoint(0, 0),
        OmrPoint(100, 0),
        OmrPoint(100, 200),
        OmrPoint(0, 200),
      ];
      const List<OmrPoint> dst = <OmrPoint>[
        OmrPoint(10, 5),
        OmrPoint(120, 12),
        OmrPoint(105, 190),
        OmrPoint(-4, 210),
      ];
      final Homography h = Homography.fromCorrespondences(src, dst);
      for (int i = 0; i < 4; i++) {
        final OmrPoint p = h.map(src[i].x, src[i].y);
        expect(p.x, closeTo(dst[i].x, 1e-6));
        expect(p.y, closeTo(dst[i].y, 1e-6));
      }
      final OmrPoint back = h.inverse().map(dst[2].x, dst[2].y);
      expect(back.x, closeTo(100, 1e-6));
      expect(back.y, closeTo(200, 1e-6));
    });

    test('rejects a degenerate (collinear) corner set', () {
      const List<OmrPoint> line = <OmrPoint>[
        OmrPoint(0, 0),
        OmrPoint(1, 0),
        OmrPoint(2, 0),
        OmrPoint(3, 0),
      ];
      expect(
        () => Homography.fromCorrespondences(line, line),
        throwsStateError,
      );
    });
  });

  group('classifyRow', () {
    test('one clear fill is the answer', () {
      final RowReading r = classifyRow(<double>[0.05, 0.9, 0.1, 0]);
      expect(r.answer, 1);
      expect(r.needsReview, isFalse);
      expect(r.blank, isFalse);
    });

    test('nothing filled and nothing faint is blank', () {
      final RowReading r = classifyRow(<double>[0, 0.01, 0.05, 0]);
      expect(r.blank, isTrue);
      expect(r.answer, isNull);
      expect(r.needsReview, isFalse);
    });

    test('faint marks with no fill need review', () {
      final RowReading r = classifyRow(<double>[0.3, 0.25, 0, 0]);
      expect(r.answer, isNull);
      expect(r.blank, isFalse);
      expect(r.needsReview, isTrue);
    });

    test('two fills are ambiguous and need review', () {
      final RowReading r = classifyRow(<double>[0.9, 0.8, 0, 0]);
      expect(r.answer, isNull);
      expect(r.needsReview, isTrue);
    });

    test('a faint secondary mark flags a clear answer for review', () {
      final RowReading r = classifyRow(<double>[0.9, 0.3, 0, 0]);
      expect(r.answer, 0);
      expect(r.needsReview, isTrue);
    });

    test('thresholds are the fixed spec values', () {
      expect(OmrThresholds.fillThreshold, 0.45);
      expect(OmrThresholds.weakThreshold, 0.22);
    });
  });

  group('composeDigits', () {
    RowReading digit(int d) =>
        RowReading(answer: d, needsReview: false, blank: false);
    const RowReading blank =
        RowReading(answer: null, needsReview: false, blank: true);
    const RowReading unclear =
        RowReading(answer: null, needsReview: true, blank: false);

    test('keeps a leading zero for a leading blank', () {
      expect(
        composeDigits(<RowReading>[blank, blank, digit(1), digit(2)]),
        '0012',
      );
    });

    test('unclear column becomes ?', () {
      expect(composeDigits(<RowReading>[digit(4), unclear, digit(2)]), '4?2');
    });

    test('blank between values becomes ?, trailing blanks are dropped', () {
      expect(
        composeDigits(<RowReading>[digit(1), blank, digit(2), blank]),
        '1?2',
      );
    });

    test('all blank returns empty string', () {
      expect(composeDigits(<RowReading>[blank, blank]), '');
    });
  });
}
