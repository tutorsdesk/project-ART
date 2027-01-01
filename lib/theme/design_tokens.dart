// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Flat, matte design tokens. Single place for every color, radius and
/// spacing value used by the app. No gradients, blur, or glossy effects.
abstract final class TdColors {
  static const Color scaffold = Color(0xFFF6F5F1);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color hairline = Color(0xFFE5E4DF);

  static const Color emerald = Color(0xFF0D4F35);
  static const Color emeraldDeep = Color(0xFF093B27);
  static const Color emeraldMid = Color(0xFF157A52);
  static const Color mint = Color(0xFFEAF4EF);

  static const Color reviewFill = Color(0xFFFEF3C7);
  static const Color reviewCta = Color(0xFFFCD34D);
  static const Color reviewCtaDeep = Color(0xFFF59E0B);
  static const Color reviewInk = Color(0xFF92400E);

  static const Color textPrimary = Color(0xFF171717);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color destructive = Color(0xFFB42318);
}

/// OMR-only colors. Kept isolated from the UI palette on purpose; never use
/// these in widgets outside the OMR sheet renderer.
abstract final class TdOmrInk {
  static const Color dropOutPink = Color(0xFFF4A6B7);
  static const Color scannerBlack = Color(0xFF000000);
}

abstract final class TdRadius {
  static const double card = 16;
  static const double control = 12;
  static const double pill = 999;
}

abstract final class TdSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

abstract final class TdBreakpoints {
  /// Past this width (Windows desktop), the shell uses a slim left rail.
  static const double railMinWidth = 900;
}
