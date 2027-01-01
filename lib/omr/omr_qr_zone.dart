import 'dart:typed_data';

import '../qr/qr_codec.dart';
import '../qr/td1_payload.dart';
import 'omr_geometry.dart';
import 'omr_rectify.dart';

/// Inclusive page-pixel rectangle.
final class OmrRect {
  const OmrRect(this.x0, this.y0, this.x1, this.y1);

  final int x0;
  final int y0;
  final int x1;
  final int y1;
}

/// Page-pixel rectangles for every dark module of [matrix], placed in the QR zone.
List<OmrRect> qrZoneDarkRects(QrMatrix matrix) {
  final int n = matrix.size;
  final int px = OmrGeometry.qrModulePx(n);
  final int ox = OmrGeometry.qrOriginX(n);
  final int oy = OmrGeometry.qrOriginY(n);
  final List<OmrRect> out = <OmrRect>[];
  for (int y = 0; y < n; y++) {
    for (int x = 0; x < n; x++) {
      if (matrix.isDark(x, y)) {
        final int x0 = ox + x * px;
        final int y0 = oy + y * px;
        out.add(OmrRect(x0, y0, x0 + px - 1, y0 + px - 1));
      }
    }
  }
  return out;
}

/// Reads and validates the td1 QR from the header zone of a rectified page.
/// Tries each symbol size 21..33. Returns the canonical payload, or null.
String? readQrZone(OmrPageRaster page) {
  for (int n = 21; n <= 33; n += 4) {
    final int px = OmrGeometry.qrModulePx(n);
    final int ox = OmrGeometry.qrOriginX(n);
    final int oy = OmrGeometry.qrOriginY(n);
    final Uint8List modules = Uint8List(n * n);
    for (int y = 0; y < n; y++) {
      for (int x = 0; x < n; x++) {
        final int cx = ox + x * px + px ~/ 2;
        final int cy = oy + y * px + px ~/ 2;
        if (cx < 0 || cy < 0 || cx >= page.width || cy >= page.height) {
          continue;
        }
        if (page.red[cy * page.width + cx] < 128) {
          modules[y * n + x] = 1;
        }
      }
    }
    final Td1Payload? payload = decodeTd1(QrMatrix(
      version: (n - 17) ~/ 4,
      size: n,
      modules: modules,
    ));
    if (payload != null) {
      return payload.encode();
    }
  }
  return null;
}
