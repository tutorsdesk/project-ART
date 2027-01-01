import 'dart:math' as math;
import 'dart:typed_data';

import 'omr_geometry.dart';
import 'omr_rectify.dart';

/// Result of the upright-orientation probe on one rectified candidate.
///
/// identity: disks on the printed question area (pink ring ink only, so low
///           variance when upright; filled answer marks are trimmed away).
/// blank:    disks on the black signature footer lines (high variance when
///           upright, low when the sheet is upside down or sideways).
final class OrientationProbe {
  const OrientationProbe({required this.identityVar, required this.blankVar});

  final double identityVar;
  final double blankVar;

  double get gap => blankVar - identityVar;

  /// Guard: identity.varMean < 60 && identity.varMean * 2 < blank.varMean.
  bool get passes => identityVar < 60 && identityVar * 2 < blankVar;
}

/// Probes one candidate orientation in page pixels (32 px disks).
OrientationProbe probeOrientation(OmrPageRaster page, OmrGeometry geo) {
  final List<double> identity = <double>[];
  for (int col = 0; col < geo.columns; col++) {
    final int rows = math.min(2, geo.questionsInColumn(col));
    for (int row = 0; row < rows; row++) {
      for (int option = 0; option < OmrGeometry.optionCount; option++) {
        identity.add(
          _diskVariance(
            page.red,
            page.width,
            page.height,
            geo.optionX(col, option),
            geo.rowY(row),
            OmrGeometry.probeRadius,
          ),
        );
      }
    }
  }
  final List<double> blank = <double>[];
  for (int i = 0; i < 6; i++) {
    blank.add(
      _diskVariance(
        page.red,
        page.width,
        page.height,
        OmrGeometry.footerX0 + 200 * i,
        OmrGeometry.footerLineY,
        OmrGeometry.probeRadius,
      ),
    );
  }
  return OrientationProbe(
    identityVar: _trimmedMean(identity),
    blankVar: _trimmedMean(blank),
  );
}

/// Mean of the lowest 70% of values. Drops outlier disks that sit on marks.
double _trimmedMean(List<double> values) {
  if (values.isEmpty) {
    return 0;
  }
  final List<double> sorted = List<double>.of(values)..sort();
  final int keep = math.max(1, (sorted.length * 0.7).ceil());
  double sum = 0;
  for (int i = 0; i < keep; i++) {
    sum += sorted[i];
  }
  return sum / keep;
}

double _diskVariance(Uint8List gray, int width, int height, int cx, int cy, int radius) {
  double sum = 0;
  double sumSq = 0;
  int count = 0;
  final int r2 = radius * radius;
  for (int dy = -radius; dy <= radius; dy++) {
    final int y = cy + dy;
    if (y < 0 || y >= height) {
      continue;
    }
    for (int dx = -radius; dx <= radius; dx++) {
      final int x = cx + dx;
      if (dx * dx + dy * dy > r2 || x < 0 || x >= width) {
        continue;
      }
      final double v = gray[y * width + x].toDouble();
      sum += v;
      sumSq += v * v;
      count++;
    }
  }
  if (count == 0) {
    return 0;
  }
  final double mean = sum / count;
  return math.max(0, sumSq / count - mean * mean);
}
