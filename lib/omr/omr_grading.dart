import 'dart:math' as math;
import 'dart:typed_data';

import 'omr_masking.dart';

/// Fixed grading sensitivity. There is intentionally no ink-intensity UI.
abstract final class OmrThresholds {
  /// A bubble at or above this dark fraction counts as filled.
  static const double fillThreshold = 0.45;

  /// A bubble at or above this (but below fill) is a faint mark → review.
  static const double weakThreshold = 0.22;

  /// Green-channel value below which a pixel belongs to pink ring ink.
  static const int ringGreenMax = 235;
}

/// Reading of one row of bubbles (a question, a digit position, or the set).
final class RowReading {
  const RowReading({
    required this.answer,
    required this.needsReview,
    required this.blank,
  });

  /// Index of the selected bubble, or null when blank or unclear.
  final int? answer;
  final bool needsReview;
  final bool blank;
}

/// Classifies a row from its bubble dark fractions.
RowReading classifyRow(List<double> ratios) {
  final List<int> filled = <int>[];
  bool weakSeen = false;
  for (int i = 0; i < ratios.length; i++) {
    final double r = ratios[i];
    if (r >= OmrThresholds.fillThreshold) {
      filled.add(i);
    } else if (r >= OmrThresholds.weakThreshold) {
      weakSeen = true;
    }
  }
  if (filled.length == 1) {
    return RowReading(
      answer: filled.first,
      needsReview: weakSeen,
      blank: false,
    );
  }
  if (filled.length > 1) {
    return const RowReading(answer: null, needsReview: true, blank: false);
  }
  return RowReading(answer: null, needsReview: weakSeen, blank: !weakSeen);
}

/// Builds a digit string from per-column readings.
/// Unclear columns become '?'. Blank columns before the first value become '0'
/// (leading zeros). Blank columns between values become '?'. Trailing blanks
/// are dropped. An all-blank row returns ''.
String composeDigits(List<RowReading> cells) {
  int last = cells.length - 1;
  while (last >= 0 && cells[last].blank) {
    last--;
  }
  if (last < 0) {
    return '';
  }
  final StringBuffer out = StringBuffer();
  bool seenValue = false;
  for (int i = 0; i <= last; i++) {
    final RowReading cell = cells[i];
    if (cell.blank) {
      out.write(seenValue ? '?' : '0');
      continue;
    }
    seenValue = true;
    final int? value = cell.answer;
    out.write(cell.needsReview || value == null ? '?' : '$value');
  }
  return out.toString();
}

/// Fraction of dark pixels inside a disk of [radius] centred on (cx, cy).
double fillRatio(OmrDarkMask mask, int cx, int cy, int radius) {
  int dark = 0;
  int total = 0;
  final int r2 = radius * radius;
  for (int dy = -radius; dy <= radius; dy++) {
    final int y = cy + dy;
    if (y < 0 || y >= mask.height) {
      continue;
    }
    for (int dx = -radius; dx <= radius; dx++) {
      if (dx * dx + dy * dy > r2) {
        continue;
      }
      final int x = cx + dx;
      if (x < 0 || x >= mask.width) {
        continue;
      }
      total++;
      if (mask.isDark(x, y)) {
        dark++;
      }
    }
  }
  return total == 0 ? 0.0 : dark / total;
}

/// Pixel offsets on the pink ring stroke (radii 13..15, 12 angles).
final List<(int, int)> _ringOffsets = _buildRingOffsets();

List<(int, int)> _buildRingOffsets() {
  const int angles = 12;
  final List<(int, int)> out = <(int, int)>[];
  for (final int radius in const <int>[13, 14, 15]) {
    for (int a = 0; a < angles; a++) {
      final double theta = 2 * math.pi * a / angles;
      out.add((
        (radius * math.cos(theta)).round(),
        (radius * math.sin(theta)).round(),
      ));
    }
  }
  return out;
}

/// Fraction of samples on a pink bubble ring, read from the green channel.
double ringPresence(Uint8List green, int width, int height, int cx, int cy) {
  int hits = 0;
  int total = 0;
  for (final (int, int) offset in _ringOffsets) {
    final int x = cx + offset.$1;
    final int y = cy + offset.$2;
    if (x < 0 || y < 0 || x >= width || y >= height) {
      continue;
    }
    total++;
    if (green[y * width + x] < OmrThresholds.ringGreenMax) {
      hits++;
    }
  }
  return total == 0 ? 0.0 : hits / total;
}
