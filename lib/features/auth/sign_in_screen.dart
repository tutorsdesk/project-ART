// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../auth/auth_service.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';
import 'auth_widgets.dart';
import 'create_account_screen.dart';
import 'forgot_password_screen.dart';

/// Sign in with the account on this device. Google is a placeholder until
/// online accounts are wired.
class SignInScreen extends StatefulWidget {
  const SignInScreen({this.auth = const LocalAuthService(), super.key});

  final AuthService auth;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
    final bool valid = _formKey.currentState?.validate() ?? false;
    if (!valid || _busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.signIn(
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) {
        return;
      }
      openWorkspace(context);
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } on Object {
      if (mounted) {
        setState(() => _error = 'Could not open local storage. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _google() async {
    try {
      await widget.auth.signInWithGoogle();
      if (mounted) {
        openWorkspace(context);
      }
    } on AuthException catch (e) {
      if (mounted) {
        showTdMessage(context, e.message);
      }
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Google sign-in is unavailable right now.');
      }
    }
  }

  void _openForgot() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => ForgotPasswordScreen(auth: widget.auth),
      ),
    );
  }

  void _openCreate() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => CreateAccountScreen(auth: widget.auth),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthFrame(
      title: 'Sign in to your desk',
      subtitle: 'Sign in to open your paper desk.',
      child: Form(
        key: _formKey,
        autovalidateMode: _autovalidate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const <String>[AutofillHints.email],
              decoration: tdInputDecoration('Email'),
              validator: (String? value) {
                final String text = value ?? '';
                if (!LocalAuthService.isValidEmail(text)) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            const SizedBox(height: TdSpace.md),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              autofillHints: const <String>[AutofillHints.password],
              decoration: tdInputDecoration(
                'Password',
                suffix: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: PhosphorIcon(
                    _obscure
                        ? PhosphorIconsRegular.eye
                        : PhosphorIconsRegular.eyeSlash,
                    color: TdColors.textSecondary,
                  ),
                ),
              ),
              validator: (String? value) {
                if ((value ?? '').isEmpty) {
                  return 'Enter your password.';
                }
                return null;
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _busy ? null : _openForgot,
                child: const TdText(
                  'Forgot password?',
                  style: TextStyle(color: TdColors.emerald),
                ),
              ),
            ),
            if (_error != null) AuthMessage(text: _error!),
            const SizedBox(height: TdSpace.sm),
            TdPrimaryButton(
              label: _busy ? 'Signing in...' : 'Sign In',
              onPressed: _busy ? null : _submit,
            ),
            const SizedBox(height: TdSpace.md),
            const AuthOrDivider(),
            const SizedBox(height: TdSpace.md),
            TdSecondaryButton(
              label: 'Continue with Google',
              onPressed: _busy ? null : _google,
            ),
            const SizedBox(height: TdSpace.sm),
            Center(
              child: TextButton(
                onPressed: _busy ? null : _openCreate,
                child: const TdText(
                  'Create account',
                  style: TextStyle(color: TdColors.emerald),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
