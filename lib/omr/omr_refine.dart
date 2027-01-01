import 'omr_geometry.dart';
import 'omr_grading.dart';
import 'omr_rectify.dart';

/// Per-column sampling offset in page pixels.
final class PanelShift {
  const PanelShift(this.dx, this.dy);

  final int dx;
  final int dy;
}

/// Maximum refinement per panel, in page pixels (clamped).
const int kMaxPanelShift = 12;

/// For each question column, searches a ±[kMaxPanelShift] window for the
/// offset where pink bubble rings line up best with the sampling grid. A shift
/// is accepted only when it strictly beats the unshifted score (0,0).
List<PanelShift> refinePanels(OmrPageRaster page, OmrGeometry geo) {
  final List<PanelShift> shifts = <PanelShift>[];
  for (int col = 0; col < geo.columns; col++) {
    final int rows = geo.questionsInColumn(col);
    if (rows <= 0) {
      shifts.add(const PanelShift(0, 0));
      continue;
    }
    final double base = _panelScore(page, geo, col, rows, 0, 0);
    double best = base;
    int bestDx = 0;
    int bestDy = 0;
    for (int dy = -kMaxPanelShift; dy <= kMaxPanelShift; dy++) {
      for (int dx = -kMaxPanelShift; dx <= kMaxPanelShift; dx++) {
        if (dx == 0 && dy == 0) {
          continue;
        }
        final double score = _panelScore(page, geo, col, rows, dx, dy);
        if (score > best) {
          best = score;
          bestDx = dx;
          bestDy = dy;
        }
      }
    }
    shifts.add(best > base ? PanelShift(bestDx, bestDy) : const PanelShift(0, 0));
  }
  return shifts;
}

double _panelScore(
  OmrPageRaster page,
  OmrGeometry geo,
  int col,
  int rows,
  int dx,
  int dy,
) {
  double score = 0;
  for (int row = 0; row < rows; row++) {
    for (int option = 0; option < OmrGeometry.optionCount; option++) {
      score += ringPresence(
        page.green,
        page.width,
        page.height,
        geo.optionX(col, option) + dx,
        geo.rowY(row) + dy,
      );
    }
  }
  return score;
}
