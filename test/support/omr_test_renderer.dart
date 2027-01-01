import 'dart:math' as math;

import 'package:pathdan/omr/omr_geometry.dart';
import 'package:pathdan/omr/omr_homography.dart';
import 'package:pathdan/omr/omr_image.dart';
import 'package:pathdan/omr/omr_qr_zone.dart';
import 'package:pathdan/qr/qr_codec.dart';
import 'package:pathdan/qr/td1_payload.dart';

const int _pinkR = 240;
const int _pinkG = 150;
const int _pinkB = 170;

/// Renders a pink drop-out sheet in upright page pixels.
///
/// [answers]: one char per question, 'A'..'D' to mark, '-' for blank.
/// [roll]: up to 10 ASCII digits; blank string for none.
/// [setIndex]: 0..3 to mark the set bubble, or null.
OmrImage renderBlankPage(
  OmrGeometry geo, {
  required String answers,
  String roll = '',
  int? setIndex,
  bool footer = true,
  Td1Payload? qr,
}) {
  assert(
    answers.length == geo.questionCount,
    'answers must match questionCount',
  );
  final OmrImage img = OmrImage.filled(
    OmrGeometry.pageWidth,
    OmrGeometry.pageHeight,
    255,
    255,
    255,
  );

  for (final OmrPoint c in OmrGeometry.pageCorners) {
    final int cx = c.x.round();
    final int cy = c.y.round();
    _fillRect(
      img,
      cx - OmrGeometry.cornerHalf,
      cy - OmrGeometry.cornerHalf,
      cx + OmrGeometry.cornerHalf,
      cy + OmrGeometry.cornerHalf,
    );
  }

  if (footer) {
    for (final int y in <int>[
      OmrGeometry.footerLineY - 1,
      OmrGeometry.footerLineY,
      OmrGeometry.footerLineY + 1,
    ]) {
      _fillRect(img, OmrGeometry.footerX0, y, OmrGeometry.footerX1, y);
    }
  }

  if (qr != null) {
    final QrMatrix matrix = encodeTd1(qr);
    for (final OmrRect r in qrZoneDarkRects(matrix)) {
      _fillRect(img, r.x0, r.y0, r.x1, r.y1);
    }
  }

  // Question rings and answer marks.
  for (int q = 0; q < geo.questionCount; q++) {
    final int column = geo.slotColumn(q);
    final int row = geo.slotRow(q);
    final int y = geo.rowY(row);
    final String letter = answers[q];
    for (int option = 0; option < OmrGeometry.optionCount; option++) {
      final int x = geo.optionX(column, option);
      _ring(img, x, y);
      if (letter == String.fromCharCode(0x41 + option)) {
        _disk(img, x, y, OmrGeometry.markRadius);
      }
    }
  }

  // Roll digits: 10 columns x 10 digit rows.
  for (int column = 0; column < OmrGeometry.rollDigits; column++) {
    final int digit = column < roll.length ? int.parse(roll[column]) : -1;
    for (int d = 0; d < 10; d++) {
      final int x = geo.identityDigitX(column);
      final int y = geo.identityDigitY(d);
      _ring(img, x, y);
      if (d == digit) {
        _disk(img, x, y, OmrGeometry.markRadius);
      }
    }
  }

  // Set bubbles.
  for (int option = 0; option < OmrGeometry.setCount; option++) {
    final int x = geo.setOptionX(option);
    _ring(img, x, OmrGeometry.setY);
    if (option == setIndex) {
      _disk(img, x, OmrGeometry.setY, OmrGeometry.markRadius);
    }
  }
  return img;
}

/// Warps a page into a 1000x1400 perspective "photo" (nearest-neighbour).
/// The page occupies a skewed quad, and the surround is mid-grey paper.
OmrImage renderPhoto(OmrImage page, {int width = 1000, int height = 1400}) {
  const List<OmrPoint> quad = <OmrPoint>[
    OmrPoint(70, 90),
    OmrPoint(930, 60),
    OmrPoint(975, 1330),
    OmrPoint(40, 1290),
  ];
  final Homography pageToPhoto = Homography.fromCorrespondences(
    OmrGeometry.pageCorners,
    quad,
  );
  final Homography photoToPage = pageToPhoto.inverse();
  final OmrImage out = OmrImage.filled(width, height, 200, 200, 200);
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      final OmrPoint p = photoToPage.map(x.toDouble(), y.toDouble());
      final int px = p.x.round();
      final int py = p.y.round();
      if (px < 0 || py < 0 || px >= page.width || py >= page.height) {
        continue;
      }
      final int src = (py * page.width + px) * 3;
      out.setPixel(x, y, page.rgb[src], page.rgb[src + 1], page.rgb[src + 2]);
    }
  }
  return out;
}

void _fillRect(OmrImage img, int x0, int y0, int x1, int y1) {
  for (int y = y0; y <= y1; y++) {
    for (int x = x0; x <= x1; x++) {
      if (x < 0 || y < 0 || x >= img.width || y >= img.height) {
        continue;
      }
      img.setPixel(x, y, 0, 0, 0);
    }
  }
}

void _ring(OmrImage img, int cx, int cy) {
  for (int y = cy - 16; y <= cy + 16; y++) {
    for (int x = cx - 16; x <= cx + 16; x++) {
      final double d = _dist(x, y, cx, cy);
      final bool inside = x >= 0 && y >= 0 && x < img.width && y < img.height;
      if (d >= 12.5 && d <= 15.5 && inside) {
        img.setPixel(x, y, _pinkR, _pinkG, _pinkB);
      }
    }
  }
}

void _disk(OmrImage img, int cx, int cy, int radius) {
  for (int y = cy - radius; y <= cy + radius; y++) {
    for (int x = cx - radius; x <= cx + radius; x++) {
      final bool inside = x >= 0 && y >= 0 && x < img.width && y < img.height;
      if (_dist(x, y, cx, cy) <= radius && inside) {
        img.setPixel(x, y, 20, 20, 20);
      }
    }
  }
}

double _dist(int x, int y, int cx, int cy) {
  final double dx = (x - cx).toDouble();
  final double dy = (y - cy).toDouble();
  return math.sqrt(dx * dx + dy * dy);
}
