import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/omr/omr_sheet_pdf.dart';

String _ascii(Uint8List bytes) => latin1.decode(bytes, allowInvalid: true);

void main() {
  for (final int count in <int>[30, 50, 100]) {
    test('${count}Q produces a valid PDF document', () async {
      final Uint8List bytes = await generateBlankOmrSheetPdf(
        questionCount: count,
      );
      final String text = _ascii(bytes);
      expect(text.startsWith('%PDF-'), isTrue);
      expect(text.trimRight().endsWith('%%EOF'), isTrue);
      expect(bytes.length, greaterThan(1000));
    });
  }

  test('QR off and QR on produce different documents', () async {
    final Uint8List off = await generateBlankOmrSheetPdf(questionCount: 30);
    final Uint8List on = await generateBlankOmrSheetPdf(
      questionCount: 30,
      includeQr: true,
      paperToken: 'Blank01',
    );
    expect(off, isNot(equals(on)));
    expect(_ascii(on).startsWith('%PDF-'), isTrue);
  });

  test('QR on without a token fails before writing anything', () async {
    await expectLater(
      generateBlankOmrSheetPdf(questionCount: 30, includeQr: true),
      throwsArgumentError,
    );
  });
}
