import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/bengali_digits.dart';
import '../core/prefs_readers.dart';

/// Preference keys for account and onboarding state. Papers, rosters and
/// scans live under their own keys and are never touched by sign-out.
const String kOnboardingSeenKey = 'onboarding_seen';
const String kSessionActiveKey = 'session_active';
const String kAccountNameKey = 'account_name';
const String kAccountOrgKey = 'account_org';
const String kAccountPhoneKey = 'account_phone';
const String kAccountEmailKey = 'account_email';
const String kAccountSaltKey = 'account_salt';
const String kAccountHashKey = 'account_hash';

/// Minimum password length accepted by both the UI and the service.
const int kMinPasswordLength = 6;

/// Error shown to the user. The message is already user-facing English.
final class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The account details the app shows and edits. The email is read-only after
/// creation.
final class AccountProfile {
  const AccountProfile({
    required this.name,
    required this.email,
    this.organization = '',
    this.phone = '',
  });

  final String name;
  final String email;
  final String organization;
  final String phone;

  AccountProfile copyWith({String? name, String? organization, String? phone}) {
    return AccountProfile(
      name: name ?? this.name,
      email: email,
      organization: organization ?? this.organization,
      phone: phone ?? this.phone,
    );
  }
}

/// Account and onboarding boundary. The UI depends only on this interface, so
/// a Supabase-backed implementation can replace [LocalAuthService] later
/// without screen changes.
abstract interface class AuthService {
  Future<bool> hasSeenOnboarding();

  Future<void> markOnboardingSeen();

  Future<bool> isSignedIn();

  /// Returns the account on this device, or null when none exists yet.
  Future<AccountProfile?> currentAccount();

  Future<void> createAccount({
    required String name,
    required String email,
    required String password,
    String organization = '',
  });

  Future<void> signIn({required String email, required String password});

  /// Not available offline. Throws [AuthException] with a friendly message.
  Future<void> signInWithGoogle();

  /// Sends no mail in local mode; the UI reports this honestly.
  Future<void> requestPasswordReset(String email);

  Future<void> updateProfile(AccountProfile profile);

  /// Ends the session only. The account and all local data are kept.
  Future<void> signOut();
}

/// Offline account store backed by SharedPreferences. One account per device.
/// The password is kept only as a salted SHA-256 digest.
final class LocalAuthService implements AuthService {
  const LocalAuthService();

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String normalizeEmail(String raw) => raw.trim().toLowerCase();

  static bool isValidEmail(String raw) =>
      _emailPattern.hasMatch(normalizeEmail(raw));

  static String _digest(String salt, String password) {
    final List<int> bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }

  static String _newSalt() {
    final Random rng = Random.secure();
    final List<int> bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64Url.encode(bytes);
  }

  @override
  Future<bool> hasSeenOnboarding() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.readBool(kOnboardingSeenKey, fallback: false);
  }

  @override
  Future<void> markOnboardingSeen() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kOnboardingSeenKey, true);
  }

  @override
  Future<bool> isSignedIn() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final bool session = prefs.readBool(kSessionActiveKey, fallback: false);
    return session && _hasAccount(prefs);
  }

  @override
  Future<AccountProfile?> currentAccount() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!_hasAccount(prefs)) {
      return null;
    }
    return _readProfile(prefs);
  }

  @override
  Future<void> createAccount({
    required String name,
    required String email,
    required String password,
    String organization = '',
  }) async {
    final String cleanName = name.trim();
    final String cleanEmail = normalizeEmail(email);
    if (cleanName.isEmpty) {
      throw const AuthException('Enter your full name.');
    }
    if (!isValidEmail(cleanEmail)) {
      throw const AuthException('Enter a valid email address.');
    }
    if (password.length < kMinPasswordLength) {
      throw const AuthException('Use at least 6 characters for the password.');
    }
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (_hasAccount(prefs)) {
      throw const AuthException(
        'This device already has an account. Sign in instead.',
      );
    }
    final String salt = _newSalt();
    await prefs.setString(kAccountNameKey, cleanName);
    await prefs.setString(kAccountOrgKey, organization.trim());
    await prefs.setString(kAccountPhoneKey, '');
    await prefs.setString(kAccountEmailKey, cleanEmail);
    await prefs.setString(kAccountSaltKey, salt);
    await prefs.setString(kAccountHashKey, _digest(salt, password));
    await prefs.setBool(kSessionActiveKey, true);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!_hasAccount(prefs)) {
      throw const AuthException(
        'No account on this device yet. Create one first.',
      );
    }
    const String generic = 'Email or password is incorrect.';
    final String stored = prefs.readString(kAccountEmailKey, fallback: '');
    if (normalizeEmail(email) != stored) {
      throw const AuthException(generic);
    }
    final String salt = prefs.readString(kAccountSaltKey, fallback: '');
    final String hash = prefs.readString(kAccountHashKey, fallback: '');
    if (_digest(salt, password) != hash) {
      throw const AuthException(generic);
    }
    await prefs.setBool(kSessionActiveKey, true);
  }

  @override
  Future<void> signInWithGoogle() async {
    throw const AuthException(
      'Google sign-in arrives with online accounts. Use email for now.',
    );
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    if (!isValidEmail(email)) {
      throw const AuthException('Enter a valid email address.');
    }
    // Local mode has no mail service. Nothing is sent and nothing leaks about
    // whether the account exists.
  }

  @override
  Future<void> updateProfile(AccountProfile profile) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (!_hasAccount(prefs)) {
      throw const AuthException('Sign in to edit your profile.');
    }
    final String name = profile.name.trim();
    if (name.isEmpty) {
      throw const AuthException('Enter your full name.');
    }
    final String phone = bengaliDigitsToAscii(profile.phone).trim();
    if (phone.isNotEmpty && !RegExp(r'^\+?[0-9 \-]{7,20}$').hasMatch(phone)) {
      throw const AuthException('Enter a valid phone number.');
    }
    await prefs.setString(kAccountNameKey, name);
    await prefs.setString(kAccountOrgKey, profile.organization.trim());
    await prefs.setString(kAccountPhoneKey, phone);
  }

  @override
  Future<void> signOut() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kSessionActiveKey, false);
  }

  static bool _hasAccount(SharedPreferences prefs) {
    return prefs.readString(kAccountEmailKey, fallback: '').isNotEmpty &&
        prefs.readString(kAccountHashKey, fallback: '').isNotEmpty;
  }

  static AccountProfile _readProfile(SharedPreferences prefs) {
    return AccountProfile(
      name: prefs.readString(kAccountNameKey, fallback: ''),
      email: prefs.readString(kAccountEmailKey, fallback: ''),
      organization: prefs.readString(kAccountOrgKey, fallback: ''),
      phone: prefs.readString(kAccountPhoneKey, fallback: ''),
    );
  }
}
