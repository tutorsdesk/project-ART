import 'package:flutter/material.dart';

import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';

/// Camera-first viewfinder: a flat mint panel, four emerald corner brackets,
/// the exam pill at top-left, the scanned counter at top-right, and a hint.
/// No blur, no gradients.
class ScanFrame extends StatelessWidget {
  const ScanFrame({
    required this.pill,
    required this.counter,
    required this.hint,
    super.key,
  });

  final Widget pill;
  final Widget counter;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TdColors.mint,
        borderRadius: BorderRadius.circular(TdRadius.card),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TdRadius.card),
        child: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: CustomPaint(painter: _BracketPainter()),
            ),
            Positioned(
              left: TdSpace.md,
              right: TdSpace.md,
              top: TdSpace.md,
              child: Row(
                children: <Widget>[
                  Flexible(child: pill),
                  const Spacer(),
                  counter,
                ],
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: TdSpace.lg),
                child: TdText(
                  hint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: TdColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Four L-shaped emerald brackets, one at each corner of the frame.
class _BracketPainter extends CustomPainter {
  const _BracketPainter();

  static const double _inset = 24;
  static const double _arm = 36;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = TdColors.emerald
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.square;
    const Offset topLeft = Offset(_inset, _inset);
    final Offset topRight = Offset(size.width - _inset, _inset);
    final Offset bottomLeft = Offset(_inset, size.height - _inset);
    final Offset bottomRight =
        Offset(size.width - _inset, size.height - _inset);
    _corner(canvas, paint, topLeft, _arm, _arm);
    _corner(canvas, paint, topRight, -_arm, _arm);
    _corner(canvas, paint, bottomLeft, _arm, -_arm);
    _corner(canvas, paint, bottomRight, -_arm, -_arm);
  }

  void _corner(Canvas canvas, Paint paint, Offset at, double dx, double dy) {
    canvas
      ..drawLine(at, at.translate(dx, 0), paint)
      ..drawLine(at, at.translate(0, dy), paint);
  }

  @override
  bool shouldRepaint(covariant _BracketPainter oldDelegate) => false;
}
