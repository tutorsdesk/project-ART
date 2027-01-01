/// A point in page or photo pixel space.
final class OmrPoint {
  const OmrPoint(this.x, this.y);

  final double x;
  final double y;
}

/// 3x3 projective transform stored row-major. Maps source to destination.
final class Homography {
  const Homography(this.m);

  final List<double> m;

  /// Solves the exact transform for four point pairs (DLT, 8x8 system).
  static Homography fromCorrespondences(
    List<OmrPoint> src,
    List<OmrPoint> dst,
  ) {
    if (src.length != 4 || dst.length != 4) {
      throw ArgumentError('Exactly four correspondences are required.');
    }
    final List<List<double>> a = List<List<double>>.generate(
      8,
      (int i) => List<double>.filled(9, 0),
    );
    for (int i = 0; i < 4; i++) {
      final double x = src[i].x;
      final double y = src[i].y;
      final double u = dst[i].x;
      final double v = dst[i].y;
      a[2 * i] = <double>[x, y, 1, 0, 0, 0, -u * x, -u * y, u];
      a[2 * i + 1] = <double>[0, 0, 0, x, y, 1, -v * x, -v * y, v];
    }
    // Gauss-Jordan elimination with partial pivoting.
    for (int col = 0; col < 8; col++) {
      int pivot = col;
      for (int r = col + 1; r < 8; r++) {
        if (a[r][col].abs() > a[pivot][col].abs()) {
          pivot = r;
        }
      }
      if (a[pivot][col].abs() < 1e-12) {
        throw StateError('Degenerate corner configuration.');
      }
      final List<double> tmp = a[col];
      a[col] = a[pivot];
      a[pivot] = tmp;
      for (int r = 0; r < 8; r++) {
        if (r == col) {
          continue;
        }
        final double factor = a[r][col] / a[col][col];
        if (factor == 0) {
          continue;
        }
        for (int c = col; c < 9; c++) {
          a[r][c] -= factor * a[col][c];
        }
      }
    }
    final List<double> solved = <double>[
      for (int i = 0; i < 8; i++) a[i][8] / a[i][i],
      1,
    ];
    return Homography(solved);
  }

  OmrPoint map(double x, double y) {
    final double w = m[6] * x + m[7] * y + m[8];
    return OmrPoint(
      (m[0] * x + m[1] * y + m[2]) / w,
      (m[3] * x + m[4] * y + m[5]) / w,
    );
  }

  /// Inverse via the adjugate. Scale does not matter for a homography.
  Homography inverse() {
    final double a = m[0];
    final double b = m[1];
    final double c = m[2];
    final double d = m[3];
    final double e = m[4];
    final double f = m[5];
    final double g = m[6];
    final double h = m[7];
    final double i = m[8];
    return Homography(<double>[
      e * i - f * h,
      c * h - b * i,
      b * f - c * e,
      f * g - d * i,
      a * i - c * g,
      c * d - a * f,
      d * h - e * g,
      b * g - a * h,
      a * e - b * d,
    ]);
  }
}
