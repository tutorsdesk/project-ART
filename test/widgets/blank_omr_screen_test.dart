import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/features/omr/blank_omr_screen.dart';

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('one QR toggle, default OFF', (WidgetTester tester) async {
    _useTallView(tester);
    await tester.pumpWidget(const MaterialApp(home: BlankOmrScreen()));
    await tester.pumpAndSettle();

    expect(find.byType(SwitchListTile), findsOneWidget);
    final SwitchListTile toggle =
        tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(toggle.value, isFalse);
    expect(find.text('30 Q'), findsOneWidget);
    expect(find.text('50 Q'), findsOneWidget);
    expect(find.text('100 Q'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Print Master'), findsOneWidget);
  });

  testWidgets('tapping the QR toggle turns it on', (WidgetTester tester) async {
    _useTallView(tester);
    await tester.pumpWidget(const MaterialApp(home: BlankOmrScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    final SwitchListTile toggle =
        tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(toggle.value, isTrue);
  });
}
