// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/auth_service.dart';
import '../../core/localization.dart';
import '../../core/prefs_readers.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';
import '../billing/plan_billing_screen.dart';
import '../help/help_support_screen.dart';
import '../profile/edit_profile_screen.dart';

const String kOfflineModeKey = 'offline_mode';

/// Settings: Offline Mode and the English | Bangla choice. There is no glass
/// or blur control. Preferences are read with type-checked readers.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({this.auth = const LocalAuthService(), super.key});

  final AuthService auth;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _offline = false;
  bool _loading = true;
  AccountProfile? _account;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (!mounted) {
        return;
      }
      setState(() {
        _offline = prefs.readBool(kOfflineModeKey, fallback: false);
      });
      await _refreshAccount();
    } on Object {
      // Defaults stay in place when preferences cannot be read.
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _refreshAccount() async {
    try {
      final AccountProfile? account = await widget.auth.currentAccount();
      if (mounted) {
        setState(() => _account = account);
      }
    } on Object {
      // The card falls back to a neutral label.
    }
  }

  Future<void> _editProfile() async {
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext _) => EditProfileScreen(auth: widget.auth),
      ),
    );
    if (saved == true && mounted) {
      await _refreshAccount();
    }
  }

  Future<void> _pickLanguage(String code) async {
    try {
      await setAppLanguage(code);
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not save this setting.');
      }
    }
  }

  Widget _languageSwitch(BuildContext context, String lang, Widget? child) {
    return SegmentedButton<String>(
      segments: const <ButtonSegment<String>>[
        ButtonSegment<String>(
          value: kLangEnglish,
          label: TdText('English'),
        ),
        ButtonSegment<String>(
          value: kLangBangla,
          label: TdText('বাংলা'),
        ),
      ],
      selected: <String>{lang},
      onSelectionChanged: (Set<String> next) {
        unawaited(_pickLanguage(next.first));
      },
    );
  }

  void _open(Widget page) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (BuildContext _) => page),
      ),
    );
  }

  Future<void> _save(String key, Object value) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is String) {
        await prefs.setString(key, value);
      }
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not save this setting.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TdText('Settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(TdSpace.md),
              children: <Widget>[
                _ProfileCard(account: _account, onTap: _editProfile),
                const SizedBox(height: TdSpace.md),
                TdCard(
                  padding: EdgeInsets.zero,
                  child: SwitchListTile(
                    title: const TdText('Offline Mode'),
                    subtitle: const TdText(
                      'Work from saved data without sync.',
                    ),
                    value: _offline,
                    onChanged: (bool v) {
                      setState(() => _offline = v);
                      unawaited(_save(kOfflineModeKey, v));
                    },
                  ),
                ),
                const SizedBox(height: TdSpace.md),
                TdCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const TdText('Language'),
                      const SizedBox(height: TdSpace.sm),
                      ValueListenableBuilder<String>(
                        valueListenable: appLanguage,
                        builder: _languageSwitch,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: TdSpace.md),
                TdCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: <Widget>[
                      ListTile(
                        leading: const PhosphorIcon(
                          PhosphorIconsRegular.creditCard,
                          color: TdColors.emerald,
                        ),
                        title: const TdText('Plan & Billing'),
                        trailing: const PhosphorIcon(
                          PhosphorIconsRegular.caretRight,
                          color: TdColors.textSecondary,
                        ),
                        onTap: () => _open(const PlanBillingScreen()),
                      ),
                      const Divider(height: 1, color: TdColors.hairline),
                      ListTile(
                        leading: const PhosphorIcon(
                          PhosphorIconsRegular.question,
                          color: TdColors.emerald,
                        ),
                        title: const TdText('Help & Support'),
                        trailing: const PhosphorIcon(
                          PhosphorIconsRegular.caretRight,
                          color: TdColors.textSecondary,
                        ),
                        onTap: () => _open(const HelpSupportScreen()),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// Profile card at the top of Settings. Opens Edit Profile.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.account, required this.onTap});

  final AccountProfile? account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AccountProfile? a = account;
    final String name = a == null || a.name.isEmpty ? 'Your name' : a.name;
    final String detail = a == null
        ? 'Sign in to set up your profile'
        : (a.organization.isNotEmpty ? a.organization : a.email);
    return TdCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: TdColors.mint,
          child: TdText(
            _initials(name),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: TdColors.emerald,
            ),
          ),
        ),
        title: TdText(name),
        subtitle: TdText(detail),
        trailing: const PhosphorIcon(
          PhosphorIconsRegular.pencilSimple,
          color: TdColors.emerald,
        ),
        onTap: onTap,
      ),
    );
  }

  static String _initials(String name) {
    final List<String> words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) {
      return '?';
    }
    final String first = words.first.substring(0, 1);
    final String second = words.length > 1 ? words[1].substring(0, 1) : '';
    return (first + second).toUpperCase();
  }
}
