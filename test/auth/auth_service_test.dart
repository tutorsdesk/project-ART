import 'package:flutter_test/flutter_test.dart';
import 'package:pathdan/auth/auth_service.dart';
import 'package:pathdan/data/local_records.dart';
import 'package:shared_preferences/shared_preferences.dart';

const LocalAuthService _auth = LocalAuthService();

Future<void> _createRahim() {
  return _auth.createAccount(
    name: 'Rahim Uddin',
    email: 'Rahim@Example.com',
    password: 'secret1',
    organization: 'Mymensingh Coaching',
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('create account, then sign in with any email casing', () async {
    await _createRahim();
    expect(await _auth.isSignedIn(), isTrue);

    await _auth.signOut();
    expect(await _auth.isSignedIn(), isFalse);

    await _auth.signIn(email: ' rahim@example.com ', password: 'secret1');
    expect(await _auth.isSignedIn(), isTrue);
  });

  test('wrong password and unknown email give the same message', () async {
    await _createRahim();
    await _auth.signOut();

    await expectLater(
      _auth.signIn(email: 'rahim@example.com', password: 'nope99'),
      throwsA(
        isA<AuthException>().having(
          (AuthException e) => e.message,
          'message',
          'Email or password is incorrect.',
        ),
      ),
    );
    await expectLater(
      _auth.signIn(email: 'other@example.com', password: 'secret1'),
      throwsA(
        isA<AuthException>().having(
          (AuthException e) => e.message,
          'message',
          'Email or password is incorrect.',
        ),
      ),
    );
  });

  test('sign-in with no account on the device asks to create one', () async {
    await expectLater(
      _auth.signIn(email: 'a@b.co', password: 'secret1'),
      throwsA(
        isA<AuthException>().having(
          (AuthException e) => e.message,
          'message',
          'No account on this device yet. Create one first.',
        ),
      ),
    );
  });

  test('the password is stored only as a salted digest', () async {
    await _createRahim();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    for (final String key in prefs.getKeys()) {
      expect(prefs.get(key), isNot('secret1'), reason: key);
    }
    expect(prefs.getString(kAccountHashKey), isNot(isEmpty));
    expect(prefs.getString(kAccountSaltKey), isNot(isEmpty));
  });

  test('one account per device: a second create is refused', () async {
    await _createRahim();
    await expectLater(
      _auth.createAccount(
        name: 'Karim',
        email: 'karim@example.com',
        password: 'secret2',
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test('create account validates name, email and password length', () async {
    await expectLater(
      _auth.createAccount(name: ' ', email: 'a@b.co', password: 'secret1'),
      throwsA(isA<AuthException>()),
    );
    await expectLater(
      _auth.createAccount(
        name: 'A',
        email: 'not-an-email',
        password: 'secret1',
      ),
      throwsA(isA<AuthException>()),
    );
    await expectLater(
      _auth.createAccount(name: 'A', email: 'a@b.co', password: '12345'),
      throwsA(isA<AuthException>()),
    );
    expect(await _auth.currentAccount(), isNull);
  });

  test('sign out ends the session but keeps the account and local data',
      () async {
    await _createRahim();
    await const PrefsPaperStore().savePaper(
      const PaperSummary(
        id: 'p1',
        title: 'Kept paper',
        status: PaperStatus.draft,
        questionCount: 40,
      ),
    );

    await _auth.signOut();

    expect(await _auth.isSignedIn(), isFalse);
    expect((await _auth.currentAccount())?.email, 'rahim@example.com');
    final List<PaperSummary> papers =
        await const PrefsPaperStore().loadPapers();
    expect(papers.single.title, 'Kept paper');
  });

  test('update profile changes name, school and phone, never email', () async {
    await _createRahim();
    await _auth.updateProfile(
      const AccountProfile(
        name: 'Rahim U.',
        email: 'ignored@example.com',
        organization: 'New Academy',
        phone: '০১৭১২৩৪৫৬৭৮',
      ),
    );
    final AccountProfile? account = await _auth.currentAccount();
    expect(account?.name, 'Rahim U.');
    expect(account?.organization, 'New Academy');
    expect(account?.phone, '01712345678');
    expect(account?.email, 'rahim@example.com');
  });

  test('update profile rejects a bad phone number', () async {
    await _createRahim();
    await expectLater(
      _auth.updateProfile(
        const AccountProfile(name: 'Rahim', email: 'x@y.co', phone: '12'),
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test('onboarding is seen once and stays seen', () async {
    expect(await _auth.hasSeenOnboarding(), isFalse);
    await _auth.markOnboardingSeen();
    expect(await _auth.hasSeenOnboarding(), isTrue);
  });

  test('a wrong-typed prefs value falls back instead of throwing', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      kOnboardingSeenKey: 'yes',
      kSessionActiveKey: 1,
    });
    expect(await _auth.hasSeenOnboarding(), isFalse);
    expect(await _auth.isSignedIn(), isFalse);
  });

  test('Google sign-in is a friendly placeholder', () async {
    await expectLater(
      _auth.signInWithGoogle(),
      throwsA(isA<AuthException>()),
    );
  });
}
