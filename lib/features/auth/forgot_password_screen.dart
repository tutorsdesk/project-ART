// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../auth/auth_service.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_ui.dart';
import 'auth_widgets.dart';

/// Password reset request. Local mode sends nothing, so the confirmation says
/// so. It never reveals whether an account exists.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({this.auth = const LocalAuthService(), super.key});

  final AuthService auth;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  bool _busy = false;
  String? _error;
  String? _confirmation;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
    final bool valid = _formKey.currentState?.validate() ?? false;
    if (!valid || _busy) {
      return;
    }
    final String email = _email.text.trim();
    setState(() {
      _busy = true;
      _error = null;
      _confirmation = null;
    });
    try {
      await widget.auth.requestPasswordReset(email);
      if (mounted) {
        setState(() {
          _confirmation = 'If an account exists for $email, a reset link will '
              'be sent once online sign-in is connected.';
        });
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } on Object {
      if (mounted) {
        setState(() => _error = 'Could not send the reset link. Try again.');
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
      title: 'Forgot password',
      subtitle: 'Enter the email you signed up with.',
      child: Form(
        key: _formKey,
        autovalidateMode: _autovalidate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: TdColors.mint,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: PhosphorIcon(
                    PhosphorIconsRegular.envelopeSimple,
                    size: 32,
                    color: TdColors.emerald,
                  ),
                ),
              ),
            ),
            const SizedBox(height: TdSpace.lg),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: tdInputDecoration('Email'),
              validator: (String? value) {
                if (!LocalAuthService.isValidEmail(value ?? '')) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
            ),
            if (_error != null) AuthMessage(text: _error!),
            if (_confirmation != null)
              AuthMessage(text: _confirmation!, isError: false),
            const SizedBox(height: TdSpace.md),
            TdPrimaryButton(
              label: _busy ? 'Sending...' : 'Send Reset Link',
              onPressed: _busy ? null : _submit,
            ),
            const SizedBox(height: TdSpace.sm),
            TdSecondaryButton(
              label: 'Back to Sign In',
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
