import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Design-system invariants: flat matte only, Phosphor-only icons,
/// no B&W sheet mode, no glass or blur code.
void main() {
  final List<File> sources = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((File f) => f.path.endsWith('.dart'))
      .toList();

  String allSource() =>
      sources.map((File f) => f.readAsStringSync()).join('\n');

  test('no Material Icons usage (Phosphor only)', () {
    expect(allSource().contains('Icons.'), isFalse);
  });

  test('no glass, blur, or gradient code', () {
    final String src = allSource();
    for (final String banned in <String>[
      'BackdropFilter',
      'ImageFilter.blur',
      'LinearGradient',
      'RadialGradient',
      'SweepGradient',
      'glassIntensity',
      'Glass Effect',
    ]) {
      expect(src.contains(banned), isFalse, reason: 'found $banned');
    }
  });

  test('no black-and-white OMR sheet mode', () {
    final String src = allSource().toLowerCase();
    expect(src.contains('bwmode'), isFalse);
    expect(src.contains('photocopy'), isFalse);
    expect(src.contains('blackandwhite'), isFalse);
  });

  test('four tab labels in the shell', () {
    final String shell = File(
      'lib/features/shell/workspace_shell.dart',
    ).readAsStringSync();
    for (final String tab in <String>[
      "'Home'",
      "'Papers'",
      "'Results'",
      "'More'",
    ]) {
      expect(shell.contains(tab), isTrue, reason: 'missing $tab');
    }
  });

  test('Blank OMR screen and preview use the pink drop-out plan', () {
    final String src = File(
      'lib/features/omr/blank_omr_screen.dart',
    ).readAsStringSync();
    expect(src.contains('generateBlankOmrSheetPdf'), isTrue);
    expect(src.contains('includeQr: _includeQr'), isTrue);
    expect(src.contains('bool _includeQr = false'), isTrue);
  });

  test('app version matches pubspec', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    final String version = File('lib/app/app_version.dart').readAsStringSync();
    expect(pubspec.contains('version: 1.0.0+1'), isTrue);
    expect(version.contains("kAppVersion = '1.0.0+1'"), isTrue);
  });
}
