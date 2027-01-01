import 'dart:math' as math;
import 'dart:typed_data';

import 'omr_homography.dart';
import 'omr_image.dart';
import 'omr_masking.dart';

/// Finds the four solid corner squares in a photo, returned in the order
/// TL, TR, BR, BL. Each quadrant is searched for the densest dark block.
/// Returns null unless all four quadrants contain a convincing square.
List<OmrPoint>? findCornerSquares(OmrImage photo) {
  final int w = photo.width;
  final int h = photo.height;
  final int n = w * h;
  final Uint8List dark = Uint8List(n);
  for (int i = 0; i < n; i++) {
    dark[i] = photo.rgb[i * 3] < 110 ? 1 : 0;
  }
  final Float64List table = integralImage(dark, w, h);
  final int box = math.max(9, w ~/ 40);
  final int half = box ~/ 2;
  final int winX = (w * 0.30).round();
  final int winY = (h * 0.30).round();
  const List<(bool, bool)> quadrants = <(bool, bool)>[
    (false, false),
    (true, false),
    (true, true),
    (false, true),
  ];

  final List<OmrPoint> found = <OmrPoint>[];
  for (final (bool, bool) quadrant in quadrants) {
    final bool right = quadrant.$1;
    final bool bottom = quadrant.$2;
    final int cxLo = math.max(half, right ? w - winX : half);
    final int cxHi = math.min(w - 1 - half, right ? w - 1 - half : winX);
    final int cyLo = math.max(half, bottom ? h - winY : half);
    final int cyHi = math.min(h - 1 - half, bottom ? h - 1 - half : winY);

    double best = -1;
    int peakX = -1;
    int peakY = -1;
    for (int cy = cyLo; cy <= cyHi; cy += 2) {
      for (int cx = cxLo; cx <= cxHi; cx += 2) {
        final double s = boxSum(
          table,
          w,
          cx - half,
          cy - half,
          cx - half + box - 1,
          cy - half + box - 1,
        );
        if (s > best) {
          best = s;
          peakX = cx;
          peakY = cy;
        }
      }
    }
    if (peakX < 0 || best < 0.6 * box * box) {
      return null;
    }

    final int radius = (box * 1.5).round();
    double sumX = 0;
    double sumY = 0;
    int count = 0;
    final int y0 = math.max(0, peakY - radius);
    final int y1 = math.min(h - 1, peakY + radius);
    final int x0 = math.max(0, peakX - radius);
    final int x1 = math.min(w - 1, peakX + radius);
    for (int y = y0; y <= y1; y++) {
      for (int x = x0; x <= x1; x++) {
        if (dark[y * w + x] == 1) {
          sumX += x;
          sumY += y;
          count++;
        }
      }
    }
    if (count == 0) {
      return null;
    }
    found.add(OmrPoint(sumX / count, sumY / count));
  }
  return found;
}
