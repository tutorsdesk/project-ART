import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/auth/auth_service.dart';
import 'package:pathdan/data/local_records.dart';
import 'package:pathdan/features/more/more_tab.dart';
import 'package:pathdan/features/profile/edit_profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/test_view.dart';

const LocalAuthService _auth = LocalAuthService();

Future<AccountProfile?> _currentAccount() => _auth.currentAccount();

Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _seedSignedInAccount(WidgetTester tester) async {
  await tester.runAsync(
    () => _auth.createAccount(
      name: 'Rahim Uddin',
      email: 'rahim@example.com',
      password: 'secret1',
      organization: 'Mymensingh Coaching',
    ),
  );
  await tester.runAsync(
    () => const PrefsPaperStore().savePaper(
      const PaperSummary(
        id: 'p1',
        title: 'Kept paper',
        status: PaperStatus.draft,
        questionCount: 40,
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('Sign Out ends the session, returns to sign in, keeps data',
      (WidgetTester tester) async {
    useTallView(tester);
    await _seedSignedInAccount(tester);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: MoreTab(auth: _auth))),
    );
    await _settle(tester);

    await tester.tap(find.text('Sign Out'));
    await _settle(tester);
    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await _settle(tester);

    expect(find.text('Sign in to your desk'), findsOneWidget);
    expect(await tester.runAsync(_auth.isSignedIn), isFalse);
    final AccountProfile? account =
        await tester.runAsync<AccountProfile?>(_currentAccount);
    expect(account?.email, 'rahim@example.com');
    final List<PaperSummary>? papers =
        await tester.runAsync(const PrefsPaperStore().loadPapers);
    expect(papers?.single.title, 'Kept paper');
  });

  testWidgets('cancelling the sign-out dialog keeps the session',
      (WidgetTester tester) async {
    useTallView(tester);
    await _seedSignedInAccount(tester);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: MoreTab(auth: _auth))),
    );
    await _settle(tester);

    await tester.tap(find.text('Sign Out'));
    await _settle(tester);
    await tester.tap(find.text('Cancel'));
    await _settle(tester);

    expect(find.text('Sign in to your desk'), findsNothing);
    expect(await tester.runAsync(_auth.isSignedIn), isTrue);
  });

  testWidgets('Edit Profile saves name and school, email stays read-only',
      (WidgetTester tester) async {
    useTallView(tester);
    await _seedSignedInAccount(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (BuildContext _) =>
                      const EditProfileScreen(auth: _auth),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await _settle(tester);

    final TextField email = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Email (read-only)'),
    );
    expect(email.readOnly, isTrue);
    expect(email.controller?.text, 'rahim@example.com');

    await tester.enterText(
      find.widgetWithText(TextField, 'Coaching / School Name'),
      'Dhaka Academy',
    );
    await tester.tap(find.text('Save Changes'));
    await _settle(tester);

    expect(find.text('Profile saved.'), findsOneWidget);
    final AccountProfile? saved =
        await tester.runAsync<AccountProfile?>(_currentAccount);
    expect(saved?.organization, 'Dhaka Academy');
    expect(saved?.name, 'Rahim Uddin');
    expect(saved?.email, 'rahim@example.com');
  });

  testWidgets('Edit Profile rejects a blank name', (WidgetTester tester) async {
    useTallView(tester);
    await _seedSignedInAccount(tester);
    await tester.pumpWidget(
      const MaterialApp(home: EditProfileScreen(auth: _auth)),
    );
    await _settle(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Full Name'),
      '   ',
    );
    await tester.tap(find.text('Save Changes'));
    await _settle(tester);

    expect(find.text('Enter your full name.'), findsOneWidget);
    final AccountProfile? saved =
        await tester.runAsync<AccountProfile?>(_currentAccount);
    expect(saved?.name, 'Rahim Uddin');
  });
}
