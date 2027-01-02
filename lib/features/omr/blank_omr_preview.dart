import 'package:flutter/widgets.dart';

import '../../omr/omr_geometry.dart';
import '../../omr/omr_sheet_plan.dart';
import '../../theme/design_tokens.dart';

/// Paints the pink drop-out sheet from the same [OmrSheetPlan] that the PDF
/// generator uses, so the preview and the printed master cannot drift apart.
class BlankOmrPreviewPainter extends CustomPainter {
  const BlankOmrPreviewPainter(this.plan);

  final OmrSheetPlan plan;

  @override
  void paint(Canvas canvas, Size size) {
    final double sx = size.width / OmrGeometry.pageWidth;
    final double sy = size.height / OmrGeometry.pageHeight;
    final Color pink = TdOmrInk.dropOutPink;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = TdColors.surface,
    );

    final Paint ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = kRingStrokePx * sx
      ..color = pink;
    final double ringRadius = (OmrGeometry.bubbleRadius - 1.5) * sx;
    for (final OmrRingPrim ring in plan.rings) {
      canvas.drawCircle(
        Offset(ring.cx * sx, ring.cy * sy),
        ringRadius,
        ringPaint,
      );
    }

    for (final OmrRectPrim rect in plan.rects) {
      canvas.drawRect(
        Rect.fromLTRB(
          rect.x0 * sx,
          rect.y0 * sy,
          (rect.x1 + 1) * sx,
          (rect.y1 + 1) * sy,
        ),
        Paint()..color = rect.isBlack ? TdOmrInk.scannerBlack : pink,
      );
    }

    for (final OmrTextPrim text in plan.texts) {
      final TextPainter painter = TextPainter(
        text: TextSpan(
          text: text.text,
          style: TextStyle(fontSize: text.size * sx, color: pink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(text.x * sx, text.y * sy));
      painter.dispose();
    }
  }

  @override
  bool shouldRepaint(BlankOmrPreviewPainter oldDelegate) {
    return oldDelegate.plan != plan;
  }
}
