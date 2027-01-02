import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/auth/auth_service.dart';
import 'package:pathdan/features/auth/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_view.dart';

const LocalAuthService _auth = LocalAuthService();

Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('Skip saves the flag and routes to sign in',
      (WidgetTester tester) async {
    useTallView(tester);
    await tester.pumpWidget(
      const MaterialApp(home: OnboardingScreen(auth: _auth)),
    );
    await tester.pump();

    await tester.tap(find.text('Skip'));
    await _settle(tester);

    expect(find.text('Sign in to your desk'), findsOneWidget);
    expect(await tester.runAsync(_auth.hasSeenOnboarding), isTrue);
  });

  testWidgets('three slides then Get Started saves the flag',
      (WidgetTester tester) async {
    useTallView(tester);
    await tester.pumpWidget(
      const MaterialApp(home: OnboardingScreen(auth: _auth)),
    );
    await tester.pump();

    expect(find.text('Build SSC papers in minutes'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await _settle(tester);
    expect(find.text('Print OMR sheets, scan in batches'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await _settle(tester);
    expect(find.text('Works offline, data stays here'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await _settle(tester);

    expect(find.text('Sign in to your desk'), findsOneWidget);
    expect(await tester.runAsync(_auth.hasSeenOnboarding), isTrue);
  });

  testWidgets('a signed-in user finishes onboarding into the workspace',
      (WidgetTester tester) async {
    useTallView(tester);
    SharedPreferences.setMockInitialValues(<String, Object>{
      kSessionActiveKey: true,
      kAccountEmailKey: 'rahim@example.com',
      kAccountHashKey: 'hash',
      kAccountSaltKey: 'salt',
    });
    await tester.pumpWidget(
      const MaterialApp(home: OnboardingScreen(auth: _auth)),
    );
    await tester.pump();

    await tester.tap(find.text('Skip'));
    await _settle(tester);

    expect(find.text('Recent'), findsOneWidget);
  });
}
