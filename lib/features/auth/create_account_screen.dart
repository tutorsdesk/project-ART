// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../auth/auth_service.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';
import 'auth_widgets.dart';

/// Creates the single account for this device, then opens the workspace.
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({this.auth = const LocalAuthService(), super.key});

  final AuthService auth;

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _organization = TextEditingController();
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _organization.dispose();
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
      await widget.auth.createAccount(
        name: _name.text,
        email: _email.text,
        password: _password.text,
        organization: _organization.text,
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
        setState(() => _error = 'Could not save your account. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthFrame(
      title: 'Create account',
      subtitle: 'Set up your desk. Your details stay on this device.',
      child: Form(
        key: _formKey,
        autovalidateMode: _autovalidate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const <String>[AutofillHints.name],
              decoration: tdInputDecoration('Full Name'),
              validator: (String? value) {
                if ((value ?? '').trim().isEmpty) {
                  return 'Enter your full name.';
                }
                return null;
              },
            ),
            const SizedBox(height: TdSpace.md),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const <String>[AutofillHints.email],
              decoration: tdInputDecoration('Email'),
              validator: (String? value) {
                if (!LocalAuthService.isValidEmail(value ?? '')) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            const SizedBox(height: TdSpace.md),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              autofillHints: const <String>[AutofillHints.newPassword],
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
                if ((value ?? '').length < kMinPasswordLength) {
                  return 'Use at least 6 characters.';
                }
                return null;
              },
            ),
            const SizedBox(height: TdSpace.md),
            TextFormField(
              controller: _organization,
              textCapitalization: TextCapitalization.words,
              decoration:
                  tdInputDecoration('Coaching / School Name (optional)'),
            ),
            if (_error != null) AuthMessage(text: _error!),
            const SizedBox(height: TdSpace.md),
            TdPrimaryButton(
              label: _busy ? 'Creating account...' : 'Create Account',
              onPressed: _busy ? null : _submit,
            ),
            const SizedBox(height: TdSpace.md),
            const TdText(
              'By creating an account you agree to the Terms and Privacy '
              'Policy.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: TdColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
