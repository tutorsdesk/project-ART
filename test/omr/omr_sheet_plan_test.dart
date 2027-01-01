import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/omr/omr_geometry.dart';
import 'package:pathdan/omr/omr_sheet_plan.dart';
import 'package:pathdan/qr/qr_codec.dart';
import 'package:pathdan/qr/td1_payload.dart';

int _bubbleCount(int questionCount) => 100 + 80 + 30 + 4 + questionCount * 4;

void main() {
  for (final int count in <int>[30, 50, 100]) {
    group('${count}Q blank sheet plan', () {
      test('has one pink ring per printed bubble', () {
        final OmrSheetPlan plan = buildOmrSheetPlan(count);
        expect(plan.rings.length, _bubbleCount(count));
      });

      test('ring centres match OmrGeometry exactly', () {
        final OmrGeometry geo = OmrGeometry.forQuestionCount(count);
        final OmrSheetPlan plan = buildOmrSheetPlan(count);
        final OmrRingPrim first = plan.rings[plan.rings.length - 4 * count];
        expect(first.cx, geo.optionX(0, 0));
        expect(first.cy, geo.rowY(0));
      });

      test('exactly four black registration squares at the page corners', () {
        final OmrSheetPlan plan = buildOmrSheetPlan(count);
        final List<OmrRectPrim> corners = plan.rects
            .where((OmrRectPrim r) => r.role == OmrRectRole.corner)
            .toList();
        expect(corners.length, 4);
        for (final OmrRectPrim r in corners) {
          expect(r.isBlack, isTrue);
        }
      });

      test('black ink is only corners, footer rule, or QR modules', () {
        final OmrSheetPlan plan = buildOmrSheetPlan(
          count,
          includeQr: true,
          paperToken: 'Blank01',
        );
        for (final OmrRectPrim r in plan.rects) {
          if (r.isBlack) {
            expect(
              <OmrRectRole>{
                OmrRectRole.corner,
                OmrRectRole.footerRule,
                OmrRectRole.qrModule,
              }.contains(r.role),
              isTrue,
            );
          }
        }
      });

      test('everything stays on the A4 page', () {
        final OmrSheetPlan plan = buildOmrSheetPlan(
          count,
          includeQr: true,
          paperToken: 'Blank01',
        );
        for (final OmrRingPrim ring in plan.rings) {
          expect(ring.cx - OmrGeometry.bubbleRadius, greaterThanOrEqualTo(0));
          expect(
            ring.cx + OmrGeometry.bubbleRadius,
            lessThan(OmrGeometry.pageWidth),
          );
          expect(
            ring.cy + OmrGeometry.bubbleRadius,
            lessThan(OmrGeometry.pageHeight),
          );
        }
        for (final OmrRectPrim r in plan.rects) {
          expect(r.x0, greaterThanOrEqualTo(0));
          expect(r.y0, greaterThanOrEqualTo(0));
          expect(r.x1, lessThan(OmrGeometry.pageWidth));
          expect(r.y1, lessThan(OmrGeometry.pageHeight));
        }
      });
    });
  }

  group('QR option', () {
    test('defaults to off: no QR modules and no token needed', () {
      final OmrSheetPlan plan = buildOmrSheetPlan(30);
      expect(plan.countRole(OmrRectRole.qrModule), 0);
    });

    test('on: QR modules equal the dark modules of the td1 symbol', () {
      const String token = 'Blank01';
      final OmrSheetPlan plan = buildOmrSheetPlan(
        30,
        includeQr: true,
        paperToken: token,
        set: 2,
      );
      final QrMatrix matrix = encodeTd1(
        const Td1Payload(paperToken: token, total: 30, set: 2),
      );
      int dark = 0;
      for (int y = 0; y < matrix.size; y++) {
        for (int x = 0; x < matrix.size; x++) {
          if (matrix.isDark(x, y)) {
            dark++;
          }
        }
      }
      expect(plan.countRole(OmrRectRole.qrModule), dark);
    });

    test('on without a token is rejected', () {
      expect(
        () => buildOmrSheetPlan(30, includeQr: true),
        throwsArgumentError,
      );
    });
  });
}
