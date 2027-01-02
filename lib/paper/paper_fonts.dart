import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

/// Bundled Bengali-capable faces for paper PDFs. Helvetica has no Bengali
/// glyphs, so PDFs must embed these instead.
const String kPaperFontRegularAsset =
    'assets/fonts/NotoSerifBengali-Regular.ttf';
const String kPaperFontBoldAsset = 'assets/fonts/NotoSerifBengali-Bold.ttf';

/// Regular and bold PDF fonts loaded from the asset bundle.
final class PaperFonts {
  const PaperFonts({required this.regular, required this.bold});

  final pw.Font regular;
  final pw.Font bold;
}

/// Loads both faces through [rootBundle]. Throws when an asset is missing,
/// which the caller reports as a failed PDF.
Future<PaperFonts> loadPaperFonts() async {
  final ByteData regular = await rootBundle.load(kPaperFontRegularAsset);
  final ByteData bold = await rootBundle.load(kPaperFontBoldAsset);
  return PaperFonts(
    regular: pw.Font.ttf(regular),
    bold: pw.Font.ttf(bold),
  );
}
