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

/// Bradley-Roth adaptive dark mask. A pixel is "dark" (1) when it is more than
/// [tolerance] below the mean of its (2*halfWindow+1)^2 neighbourhood. Applied
/// to the red channel, so pink drop-out ink reads as paper and only black marks
/// survive.
Uint8List bradleyRothDarkMask(
  Uint8List gray,
  int width,
  int height, {
  int halfWindow = 15,
  double tolerance = 0.15,
}) {
  final Float64List table = integralImage(gray, width, height);
  final Uint8List mask = Uint8List(width * height);
  for (int y = 0; y < height; y++) {
    final int y0 = y - halfWindow < 0 ? 0 : y - halfWindow;
    final int y1 = y + halfWindow >= height ? height - 1 : y + halfWindow;
    for (int x = 0; x < width; x++) {
      final int x0 = x - halfWindow < 0 ? 0 : x - halfWindow;
      final int x1 = x + halfWindow >= width ? width - 1 : x + halfWindow;
      final double area = ((x1 - x0 + 1) * (y1 - y0 + 1)).toDouble();
      final double mean = boxSum(table, width, x0, y0, x1, y1) / area;
      if (gray[y * width + x] < mean * (1 - tolerance)) {
        mask[y * width + x] = 1;
      }
    }
  }
  return mask;
}
