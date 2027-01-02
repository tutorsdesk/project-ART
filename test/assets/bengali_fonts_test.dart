import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/paper/paper_document.dart';
import 'package:pathdan/paper/paper_pdf.dart';

const List<String> _fontAssets = <String>[
  'assets/fonts/HindSiliguri-Regular.ttf',
  'assets/fonts/NotoSerifBengali-Regular.ttf',
  'assets/fonts/NotoSerifBengali-Bold.ttf',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final String path in _fontAssets) {
    test('$path loads from the bundle as a TrueType font', () async {
      final ByteData data = await rootBundle.load(path);
      expect(data.lengthInBytes, greaterThan(100000));
      // TrueType sfnt version 1.0, not an HTML error page.
      expect(data.getUint32(0), 0x00010000);
    });
  }

  test('pubspec registers both families and the bold weight', () {
    final String yaml = File('pubspec.yaml').readAsStringSync();
    expect(yaml, contains('family: HindSiliguri'));
    expect(yaml, contains('family: NotoSerifBengali'));
    expect(yaml, contains('asset: assets/fonts/NotoSerifBengali-Bold.ttf'));
    expect(yaml, contains('weight: 700'));
  });

  test('a Bengali paper builds as a PDF with the bundled fonts', () async {
    const PaperDocument doc = PaperDocument(
      id: 'bn',
      title: 'পদার্থবিজ্ঞান',
      subject: 'Physics',
      year: '2027',
      timeLimitMinutes: 180,
      questions: <PaperQuestion>[
        PaperQuestion(
          id: 'q1',
          kind: QuestionKind.mcq,
          text: 'বলের একক কী?',
          marks: 1,
          options: <String>['নিউটন', 'জুল'],
        ),
      ],
    );
    final Uint8List bytes = await buildPaperPdf(doc);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
