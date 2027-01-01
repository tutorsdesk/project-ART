import 'dart:math' as math;

import 'omr_geometry.dart';
import 'omr_rectify.dart';

/// Result of the upright-orientation probe on one candidate.
///
/// identityVar: disks on the printed question area. Pink ring ink only, so low
///              variance when upright. Filled answer marks are trimmed away.
/// blankVar:    disks on the black signature footer lines. High variance when
///              upright, low when the sheet is upside down or sideways.
final class OrientationProbe {
  const OrientationProbe({required this.identityVar, required this.blankVar});

  final double identityVar;
  final double blankVar;

  double get gap => blankVar - identityVar;

  /// Guard: identity.varMean < 60 && identity.varMean * 2 < blank.varMean.
  bool get passes => identityVar < 60 && identityVar * 2 < blankVar;
}

/// Probes one candidate orientation. Only the probe disks are sampled, so the
/// sheet never has to be fully warped for candidates that fail.
OrientationProbe probeOrientation(OmrRedSampler redAt, OmrGeometry geo) {
  final List<double> identity = <double>[];
  for (final OmrBubbleGrid grid in geo.questionGrids) {
    final int rows = math.min(2, grid.cells);
    for (int row = 0; row < rows; row++) {
      for (int option = 0; option < OmrGeometry.optionCount; option++) {
        identity.add(
          _diskVariance(
            redAt,
            grid.centerX(row, option),
            grid.centerY(row, option),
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
        redAt,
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

double _diskVariance(OmrRedSampler redAt, int cx, int cy, int radius) {
  double sum = 0;
  double sumSq = 0;
  int count = 0;
  final int r2 = radius * radius;
  for (int dy = -radius; dy <= radius; dy++) {
    for (int dx = -radius; dx <= radius; dx++) {
      if (dx * dx + dy * dy > r2) {
        continue;
      }
      final double v =
          redAt((cx + dx).toDouble(), (cy + dy).toDouble()).toDouble();
      sum += v;
      sumSq += v * v;
      count++;
    }
  }
  if (count == 0) {
    return 0.0;
  }
  final double mean = sum / count;
  return math.max(0.0, sumSq / count - mean * mean);
}
