// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../auth/auth_service.dart';
import '../../core/localization.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';
import '../auth/auth_widgets.dart';

/// Edit name, coaching or school, and phone. Email is shown read-only because
/// it is the sign-in identity on this device.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({this.auth = const LocalAuthService(), super.key});

  final AuthService auth;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _organization = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _email = TextEditingController();
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  bool _loading = true;
  bool _busy = false;
  bool _hasAccount = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _name.dispose();
    _organization.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final AccountProfile? account = await widget.auth.currentAccount();
      if (!mounted) {
        return;
      }
      if (account == null) {
        setState(() => _error = 'Sign in to edit your profile.');
      } else {
        _hasAccount = true;
        _name.text = account.name;
        _organization.text = account.organization;
        _phone.text = account.phone;
        _email.text = account.email;
      }
    } on Object {
      if (mounted) {
        setState(() => _error = 'Could not load your profile.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _save() async {
    setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
    final bool valid = _formKey.currentState?.validate() ?? false;
    if (!valid || _busy || !_hasAccount) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.updateProfile(
        AccountProfile(
          name: _name.text,
          email: _email.text,
          organization: _organization.text,
          phone: _phone.text,
        ),
      );
      if (!mounted) {
        return;
      }
      showTdMessage(context, 'Profile saved.');
      Navigator.of(context).pop(true);
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not save your profile. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TdText('Edit Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(TdSpace.md),
              children: <Widget>[
                if (_hasAccount) _form(),
                if (_error != null) AuthMessage(text: _error!),
              ],
            ),
    );
  }

  Widget _form() {
    return Form(
      key: _formKey,
      autovalidateMode: _autovalidate,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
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
            controller: _organization,
            textCapitalization: TextCapitalization.words,
            decoration: tdInputDecoration('Coaching / School Name'),
          ),
          const SizedBox(height: TdSpace.md),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: tdInputDecoration('Phone (optional)'),
            validator: (String? value) {
              final String digits = (value ?? '').replaceAll(
                RegExp(r'[^0-9০-৯]'),
                '',
              );
              if (digits.isNotEmpty && digits.length < 7) {
                return 'Enter a valid phone number.';
              }
              return null;
            },
          ),
          const SizedBox(height: TdSpace.md),
          TextFormField(
            controller: _email,
            readOnly: true,
            decoration: tdInputDecoration('Email (read-only)').copyWith(
              helperText: context.tr(
                'Email is your sign-in and cannot be changed here.',
              ),
              suffixIcon: const Padding(
                padding: EdgeInsets.all(12),
                child: PhosphorIcon(
                  PhosphorIconsRegular.lockKey,
                  color: TdColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: TdSpace.lg),
          TdPrimaryButton(
            label: _busy ? 'Saving...' : 'Save Changes',
            onPressed: _busy ? null : _save,
          ),
        ],
      ),
    );
  }
}
