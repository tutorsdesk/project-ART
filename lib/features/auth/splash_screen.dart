import 'dart:async';

// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/app_version.dart';
import '../../auth/auth_service.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';
import '../shell/workspace_shell.dart';
import 'onboarding_screen.dart';
import 'sign_in_screen.dart';

/// Splash / loading. Routes offline, from local state only:
/// onboarding (first launch) → sign in (signed out) → home (signed in).
/// If local state cannot be read, the safe choice is the sign-in screen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({this.auth = const LocalAuthService(), super.key});

  final AuthService auth;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const Duration _minimumShow = Duration(milliseconds: 900);

  @override
  void initState() {
    super.initState();
    unawaited(_route());
  }

  Future<void> _route() async {
    final Future<void> minimum = Future<void>.delayed(_minimumShow);
    final Widget next = await _destination();
    await minimum;
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (BuildContext _) => next),
    );
  }

  Future<Widget> _destination() async {
    try {
      final bool seen = await widget.auth.hasSeenOnboarding();
      if (!seen) {
        return OnboardingScreen(auth: widget.auth);
      }
      final bool signedIn = await widget.auth.isSignedIn();
      if (signedIn) {
        return const WorkspaceShell();
      }
      return SignInScreen(auth: widget.auth);
    } on Object {
      return SignInScreen(auth: widget.auth);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const Spacer(),
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: TdColors.emerald,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Center(
                child: PhosphorIcon(
                  PhosphorIconsRegular.bookOpenText,
                  size: 48,
                  color: TdColors.surface,
                ),
              ),
            ),
            const SizedBox(height: TdSpace.lg),
            const TdText(
              kAppName,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: TdColors.emerald,
              ),
            ),
            const SizedBox(height: TdSpace.sm),
            const TdText(
              'Preparing your desk...',
              style: TextStyle(color: TdColors.textSecondary),
            ),
            const SizedBox(height: TdSpace.lg),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: TdColors.emerald,
              ),
            ),
            const Spacer(),
            const Padding(
              padding: EdgeInsets.only(bottom: TdSpace.md),
              child: TdText(
                'Version $kAppVersion',
                style: TextStyle(
                  fontSize: 12,
                  color: TdColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
