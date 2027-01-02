import 'package:flutter/material.dart';

import '../../theme/design_tokens.dart';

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
                child: Text(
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
    const double l = _inset;
    final double r = size.width - _inset;
    const double t = _inset;
    final double b = size.height - _inset;
    canvas
      ..drawLine(Offset(l, t), Offset(l + _arm, t), paint)
      ..drawLine(Offset(l, t), Offset(l, t + _arm), paint)
      ..drawLine(Offset(r, t), Offset(r - _arm, t), paint)
      ..drawLine(Offset(r, t), Offset(r, t + _arm), paint)
      ..drawLine(Offset(l, b), Offset(l + _arm, b), paint)
      ..drawLine(Offset(l, b), Offset(l, b - _arm), paint)
      ..drawLine(Offset(r, b), Offset(r - _arm, b), paint)
      ..drawLine(Offset(r, b), Offset(r, b - _arm), paint);
  }

  @override
  bool shouldRepaint(covariant _BracketPainter oldDelegate) => false;
}
