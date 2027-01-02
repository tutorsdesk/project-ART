import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/auth/auth_service.dart';
import 'package:pathdan/features/auth/create_account_screen.dart';
import 'package:pathdan/features/auth/sign_in_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_view.dart';

const LocalAuthService _auth = LocalAuthService();

Future<AccountProfile?> _currentAccount() => _auth.currentAccount();

Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('sign in shows field errors before any request',
      (WidgetTester tester) async {
    useTallView(tester);
    await tester.pumpWidget(
      const MaterialApp(home: SignInScreen(auth: _auth)),
    );
    await tester.pump();

    await tester.tap(find.text('Sign In'));
    await tester.pump();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
  });

  testWidgets('sign in with no local account explains what to do',
      (WidgetTester tester) async {
    useTallView(tester);
    await tester.pumpWidget(
      const MaterialApp(home: SignInScreen(auth: _auth)),
    );
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'rahim@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret1',
    );
    await tester.tap(find.text('Sign In'));
    await _settle(tester);

    expect(
      find.text('No account on this device yet. Create one first.'),
      findsOneWidget,
    );
    expect(find.text('Recent'), findsNothing);
  });

  testWidgets('password visibility toggles', (WidgetTester tester) async {
    useTallView(tester);
    await tester.pumpWidget(
      const MaterialApp(home: SignInScreen(auth: _auth)),
    );
    await tester.pump();

    EditableText field() => tester.widget<EditableText>(
          find.descendant(
            of: find.widgetWithText(TextFormField, 'Password'),
            matching: find.byType(EditableText),
          ),
        );
    expect(field().obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(field().obscureText, isFalse);
  });

  testWidgets('forgot password confirms inline without revealing accounts',
      (WidgetTester tester) async {
    useTallView(tester);
    await tester.pumpWidget(
      const MaterialApp(home: SignInScreen(auth: _auth)),
    );
    await tester.pump();

    await tester.tap(find.text('Forgot password?'));
    await _settle(tester);
    expect(find.text('Send Reset Link'), findsOneWidget);

    // Sign In stays mounted underneath, so target the pushed screen's field.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email').last,
      'rahim@example.com',
    );
    await tester.tap(find.text('Send Reset Link'));
    await _settle(tester);

    expect(
      find.textContaining('a reset link will be sent once online sign-in'),
      findsOneWidget,
    );
    expect(find.text('Back to Sign In'), findsOneWidget);
  });

  testWidgets('create account validates every required field',
      (WidgetTester tester) async {
    useTallView(tester);
    await tester.pumpWidget(
      const MaterialApp(home: CreateAccountScreen(auth: _auth)),
    );
    await tester.pump();

    await tester.tap(find.text('Create Account'));
    await tester.pump();

    expect(find.text('Enter your full name.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Use at least 6 characters.'), findsOneWidget);
    expect(find.textContaining('Terms and Privacy'), findsOneWidget);
  });

  testWidgets('a valid create account saves the account and opens home',
      (WidgetTester tester) async {
    useTallView(tester);
    await tester.pumpWidget(
      const MaterialApp(home: CreateAccountScreen(auth: _auth)),
    );
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full Name'),
      'Rahim Uddin',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'rahim@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret1',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Coaching / School Name (optional)'),
      'Mymensingh Coaching',
    );
    await tester.tap(find.text('Create Account'));
    await _settle(tester);

    expect(find.text('Recent'), findsOneWidget);
    final AccountProfile? saved =
        await tester.runAsync<AccountProfile?>(_currentAccount);
    expect(saved?.organization, 'Mymensingh Coaching');
    expect(saved?.email, 'rahim@example.com');
  });
}
