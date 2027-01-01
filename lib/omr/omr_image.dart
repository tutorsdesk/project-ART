import 'dart:typed_data';

/// Interleaved RGB raster without alpha. Pure Dart, so it runs on Windows and
/// in headless CI without any platform plugin.
final class OmrImage {
  OmrImage(this.width, this.height, this.rgb)
    : assert(
        rgb.length == width * height * 3,
        'rgb must be width * height * 3',
      );

  factory OmrImage.filled(int width, int height, int r, int g, int b) {
    final Uint8List data = Uint8List(width * height * 3);
    for (int i = 0; i < data.length; i += 3) {
      data[i] = r;
      data[i + 1] = g;
      data[i + 2] = b;
    }
    return OmrImage(width, height, data);
  }

  final int width;
  final int height;
  final Uint8List rgb;

  int channel(int x, int y, int c) => rgb[(y * width + x) * 3 + c];

  void setPixel(int x, int y, int r, int g, int b) {
    final int i = (y * width + x) * 3;
    rgb[i] = r;
    rgb[i + 1] = g;
    rgb[i + 2] = b;
  }

  /// Rotates clockwise by [quarterTurns] x 90 degrees.
  OmrImage rotatedQuarterTurns(int quarterTurns) {
    final int turns = ((quarterTurns % 4) + 4) % 4;
    OmrImage current = this;
    for (int t = 0; t < turns; t++) {
      current = current._rotateClockwise();
    }
    return current;
  }

  OmrImage _rotateClockwise() {
    final int newWidth = height;
    final int newHeight = width;
    final Uint8List out = Uint8List(newWidth * newHeight * 3);
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final int newX = height - 1 - y;
        final int newY = x;
        final int src = (y * width + x) * 3;
        final int dst = (newY * newWidth + newX) * 3;
        out[dst] = rgb[src];
        out[dst + 1] = rgb[src + 1];
        out[dst + 2] = rgb[src + 2];
      }
    }
    return OmrImage(newWidth, newHeight, out);
  }
}
