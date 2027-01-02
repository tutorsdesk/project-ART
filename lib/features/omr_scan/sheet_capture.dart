import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../omr/omr_bridge.dart';
import '../../omr/omr_scanner.dart';

/// Where a sheet photo comes from.
enum ScanSource { camera, gallery }

/// Picks one photo and returns its bytes, or null when the user cancels.
typedef SheetCapture = Future<Uint8List?> Function(ScanSource source);

/// Grades one photo. Injected so screens and tests never need a real camera.
typedef SheetScanner = Future<OmrSheetResult> Function(
  Uint8List bytes,
  int questionCount,
);

/// Live capture needs a camera plugin. It is enabled on Android and iOS only.
/// Windows and web get Gallery import.
bool get cameraCaptureSupported {
  if (kIsWeb) {
    return false;
  }
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}

/// Default capture: the system camera or the file picker.
Future<Uint8List?> pickSheetBytes(ScanSource source) async {
  final XFile? file = await ImagePicker().pickImage(
    source: source == ScanSource.camera
        ? ImageSource.camera
        : ImageSource.gallery,
  );
  if (file == null) {
    return null;
  }
  return file.readAsBytes();
}

/// Default scanner. Decoding and grading run in a background isolate.
Future<OmrSheetResult> runSheetScan(Uint8List bytes, int questionCount) {
  return scanSheetBytes(bytes, questionCount: questionCount);
}
