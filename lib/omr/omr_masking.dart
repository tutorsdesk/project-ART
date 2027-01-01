import 'dart:typed_data';

/// Summed-area table with a leading zero row and column: size (w+1)*(h+1).
Float64List integralImage(Uint8List values, int width, int height) {
  final int stride = width + 1;
  final Float64List out = Float64List(stride * (height + 1));
  for (int y = 0; y < height; y++) {
    double rowSum = 0;
    for (int x = 0; x < width; x++) {
      rowSum += values[y * width + x];
      out[(y + 1) * stride + x + 1] = out[y * stride + x + 1] + rowSum;
    }
  }
  return out;
}

/// Inclusive box sum from an [integralImage] table.
double boxSum(Float64List table, int width, int x0, int y0, int x1, int y1) {
  final int stride = width + 1;
  return table[(y1 + 1) * stride + (x1 + 1)] -
      table[y0 * stride + (x1 + 1)] -
      table[(y1 + 1) * stride + x0] +
      table[y0 * stride + x0];
}

/// Bradley-Roth adaptive dark mask, evaluated per pixel on demand. A pixel is
/// dark when it is more than [tolerance] below the mean of its neighbourhood.
/// Built on the red channel, so pink drop-out ink reads as paper and only
/// black marks survive.
final class OmrDarkMask {
  OmrDarkMask(
    Uint8List red,
    this.width,
    this.height, {
    this.halfWindow = 15,
    this.tolerance = 0.15,
  }) {
    _red = red;
    _table = integralImage(red, width, height);
  }

  final int width;
  final int height;
  final int halfWindow;
  final double tolerance;
  late final Uint8List _red;
  late final Float64List _table;

  bool isDark(int x, int y) {
    final int x0 = x - halfWindow < 0 ? 0 : x - halfWindow;
    final int y0 = y - halfWindow < 0 ? 0 : y - halfWindow;
    final int x1 = x + halfWindow >= width ? width - 1 : x + halfWindow;
    final int y1 = y + halfWindow >= height ? height - 1 : y + halfWindow;
    final double area = ((x1 - x0 + 1) * (y1 - y0 + 1)).toDouble();
    final double mean = boxSum(_table, width, x0, y0, x1, y1) / area;
    return _red[y * width + x] < mean * (1 - tolerance);
  }
}
