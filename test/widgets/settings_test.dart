import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/features/more/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('settings has no glass slider', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Offline Mode'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Bangla'), findsOneWidget);
    expect(find.byType(Slider), findsNothing);
    expect(find.textContaining('Glass'), findsNothing);
  });
}
