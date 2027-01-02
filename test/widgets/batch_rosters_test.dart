import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/features/rosters/batch_rosters_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('create a batch, paste a list, and import it',
      (WidgetTester tester) async {
    _useTallView(tester);
    await tester.pumpWidget(
      const MaterialApp(home: BatchRostersScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('No batches yet. Create a batch, then paste a roll list.'),
        findsOneWidget);

    await tester.tap(find.text('New batch'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Section A');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Section A'), findsWidgets);
    expect(find.text('0 students'), findsOneWidget);

    await tester.tap(find.text('Paste List'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Roll,Name\n101,Rahim\n102 - Karim\n102,Duplicate\n০০১০৩ Jamal',
    );
    await tester.pump();
    expect(find.text('Import 3'), findsOneWidget);

    await tester.tap(find.text('Import 3'));
    await tester.pumpAndSettle();

    expect(find.text('3 students'), findsOneWidget);
    expect(find.text('Rahim'), findsOneWidget);
    expect(find.text('Karim'), findsOneWidget);
    expect(find.text('Jamal'), findsOneWidget);
  });
}
