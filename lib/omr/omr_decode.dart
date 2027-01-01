import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'omr_image.dart';

/// Longest edge kept after decoding. Larger photos are downscaled, which keeps
/// per-scan cost bounded. Geometry is page-relative, so scale does not matter.
const int kMaxDecodedWidth = 1600;

/// Decodes JPEG or PNG bytes (camera or gallery) into an [OmrImage].
/// Applies EXIF orientation and caps the width. Returns null when the bytes
/// are not a readable image. Pure Dart, so it is safe on Windows and in
/// isolates.
OmrImage? decodeSheetBytes(Uint8List bytes) {
  final img.Image? decoded = img.decodeImage(bytes);
  if (decoded == null) {
    return null;
  }
  img.Image oriented = img.bakeOrientation(decoded);
  if (oriented.width > kMaxDecodedWidth) {
    oriented = img.copyResize(oriented, width: kMaxDecodedWidth);
  }
  final int w = oriented.width;
  final int h = oriented.height;
  final Uint8List rgb = Uint8List(w * h * 3);
  int i = 0;
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      final img.Pixel p = oriented.getPixel(x, y);
      rgb[i] = p.r.toInt();
      rgb[i + 1] = p.g.toInt();
      rgb[i + 2] = p.b.toInt();
      i += 3;
    }
  }
  return OmrImage(w, h, rgb);
}
