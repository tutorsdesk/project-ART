import 'dart:math' as math;
import 'dart:typed_data';

import 'omr_geometry.dart';
import 'omr_homography.dart';
import 'omr_image.dart';

/// A sheet warped into upright page pixels (1654 x 2339). Only the red channel
/// (drop-out and grading) and green channel (ring detection) are kept.
final class OmrPageRaster {
  const OmrPageRaster({
    required this.red,
    required this.green,
    this.width = OmrGeometry.pageWidth,
    this.height = OmrGeometry.pageHeight,
  });

  final Uint8List red;
  final Uint8List green;
  final int width;
  final int height;
}

/// Reads the red channel at a page coordinate (0..255).
typedef OmrRedSampler = int Function(double x, double y);

/// Red-channel sampler that maps page coordinates into the photo on demand.
/// Used by the orientation probe so candidates are never fully warped.
OmrRedSampler photoRedSampler(OmrImage photo, Homography pageToPhoto) {
  return (double x, double y) {
    final OmrPoint p = pageToPhoto.map(x, y);
    return sampleBilinear(photo, p.x, p.y, 0);
  };
}

/// Inverse-maps every page pixel through [pageToPhoto] and samples the photo.
OmrPageRaster rectifyToPage({
  required OmrImage photo,
  required Homography pageToPhoto,
}) {
  const int w = OmrGeometry.pageWidth;
  const int h = OmrGeometry.pageHeight;
  final Uint8List red = Uint8List(w * h);
  final Uint8List green = Uint8List(w * h);
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      final OmrPoint p = pageToPhoto.map(x.toDouble(), y.toDouble());
      final int i = y * w + x;
      red[i] = sampleBilinear(photo, p.x, p.y, 0);
      green[i] = sampleBilinear(photo, p.x, p.y, 1);
    }
  }
  return OmrPageRaster(red: red, green: green);
}

/// Bilinear sample of one channel. Points outside the photo read as white.
int sampleBilinear(OmrImage img, double x, double y, int channel) {
  if (x < 0 || y < 0 || x > img.width - 1 || y > img.height - 1) {
    return 255;
  }
  final int x0 = x.floor();
  final int y0 = y.floor();
  final int x1 = math.min(x0 + 1, img.width - 1);
  final int y1 = math.min(y0 + 1, img.height - 1);
  final double fx = x - x0;
  final double fy = y - y0;
  final double top =
      img.channel(x0, y0, channel) * (1 - fx) + img.channel(x1, y0, channel) * fx;
  final double bottom =
      img.channel(x0, y1, channel) * (1 - fx) + img.channel(x1, y1, channel) * fx;
  return (top * (1 - fy) + bottom * fy).round();
}
