import 'omr_geometry.dart';
import 'omr_grading.dart';
import 'omr_rectify.dart';

/// Per-panel sampling offset in page pixels.
final class PanelShift {
  const PanelShift(this.dx, this.dy);

  final int dx;
  final int dy;
}

/// Maximum refinement per panel, in page pixels (clamped).
const int kMaxPanelShift = 12;

/// Refines every grid (roll, registration, subject code, set code, and each
/// question column). For each grid, searches ±[kMaxPanelShift] for the offset
/// where pink bubble rings line up best. A shift is accepted only when it
/// strictly beats the unshifted score (0,0). Result is aligned with [grids].
List<PanelShift> refinePanels(OmrPageRaster page, List<OmrBubbleGrid> grids) {
  return <PanelShift>[
    for (final OmrBubbleGrid grid in grids) _refineGrid(page, grid),
  ];
}

PanelShift _refineGrid(OmrPageRaster page, OmrBubbleGrid grid) {
  final double base = _gridScore(page, grid, 0, 0);
  double best = base;
  int bestDx = 0;
  int bestDy = 0;
  for (int dy = -kMaxPanelShift; dy <= kMaxPanelShift; dy++) {
    for (int dx = -kMaxPanelShift; dx <= kMaxPanelShift; dx++) {
      if (dx == 0 && dy == 0) {
        continue;
      }
      final double score = _gridScore(page, grid, dx, dy);
      if (score > best) {
        best = score;
        bestDx = dx;
        bestDy = dy;
      }
    }
  }
  return best > base ? PanelShift(bestDx, bestDy) : const PanelShift(0, 0);
}

double _gridScore(OmrPageRaster page, OmrBubbleGrid grid, int dx, int dy) {
  double score = 0;
  for (int cell = 0; cell < grid.cells; cell++) {
    for (int choice = 0; choice < grid.choices; choice++) {
      score += ringPresence(
        page.green,
        page.width,
        page.height,
        grid.centerX(cell, choice) + dx,
        grid.centerY(cell, choice) + dy,
      );
    }
  }
  return score;
}
