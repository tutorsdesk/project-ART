import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// Gives widget tests a phone-sized view tall enough for scrolling forms.
void useTallView(WidgetTester tester, {double height = 1400}) {
  tester.view.physicalSize = Size(800, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
