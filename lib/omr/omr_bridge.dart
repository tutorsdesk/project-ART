import 'dart:isolate';
import 'dart:typed_data';

import 'omr_decode.dart';
import 'omr_image.dart';
import 'omr_scanner.dart';

/// Scans encoded photo bytes off the UI thread. Decoding and grading both run
/// in a background isolate, so a camera or gallery scan never blocks a frame.
Future<OmrSheetResult> scanSheetBytes(
  Uint8List bytes, {
  required int questionCount,
}) {
  return Isolate.run(
    () => scanSheetBytesSync(bytes, questionCount: questionCount),
  );
}

/// Synchronous form used inside the isolate and by headless tests.
OmrSheetResult scanSheetBytesSync(
  Uint8List bytes, {
  required int questionCount,
}) {
  final OmrImage? photo = decodeSheetBytes(bytes);
  if (photo == null) {
    return OmrSheetResult(
      status: OmrScanStatus.decodeFailed,
      questionCount: questionCount,
    );
  }
  return scanSheet(photo, questionCount: questionCount);
}
