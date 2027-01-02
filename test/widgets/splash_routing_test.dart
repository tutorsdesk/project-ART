import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/auth/auth_service.dart';
import 'package:pathdan/features/auth/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pumps long enough for the 900 ms splash minimum and the route transition.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Map<String, Object> _account() {
  return <String, Object>{
    kAccountNameKey: 'Rahim',
    kAccountEmailKey: 'rahim@example.com',
    kAccountSaltKey: 'salt',
    kAccountHashKey: 'hash',
  };
}

void main() {
  testWidgets('first launch goes to onboarding', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await _settle(tester);

    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('seen onboarding and signed out goes to sign in',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kOnboardingSeenKey: true,
    });
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await _settle(tester);

    expect(find.text('Sign in to your desk'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('seen onboarding and signed in goes straight to home',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kOnboardingSeenKey: true,
      kSessionActiveKey: true,
      ..._account(),
    });
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await _settle(tester);

    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Sign in to your desk'), findsNothing);
  });

  testWidgets('splash shows name, subtitle and version footer',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pump();

    expect(find.text('পাঠদান'), findsOneWidget);
    expect(find.text('Preparing your desk...'), findsOneWidget);
    expect(find.text('Version 1.0.0+1'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    // Drain the minimum-show timer so the test ends with no pending work.
    await _settle(tester);
  });
}
