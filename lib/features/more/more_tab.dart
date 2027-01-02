// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../auth/auth_service.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_ui.dart';
import '../auth/sign_in_screen.dart';
import '../omr/blank_omr_screen.dart';
import '../rosters/batch_rosters_screen.dart';
import 'coming_soon_screen.dart';
import 'settings_screen.dart';

/// More tab: Tools and Account & App.
class MoreTab extends StatelessWidget {
  const MoreTab({this.auth = const LocalAuthService(), super.key});

  final AuthService auth;

  /// Ends the session and returns to Sign In. Papers, rosters and scans stay
  /// on the device, and the account is kept so the user can sign back in.
  Future<void> _confirmSignOut(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'You can sign in again at any time. Your papers, rosters and '
          'scans stay on this device.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: TdColors.destructive),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    try {
      await auth.signOut();
    } on Object {
      if (context.mounted) {
        showTdMessage(context, 'Could not sign out. Try again.');
      }
      return;
    }
    if (!context.mounted) {
      return;
    }
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => SignInScreen(auth: auth),
      ),
      (Route<dynamic> _) => false,
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (BuildContext _) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(TdSpace.md),
        children: <Widget>[
          const Text(
            'More',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: TdColors.textPrimary,
            ),
          ),
          const SizedBox(height: TdSpace.md),
          const _SectionLabel('Tools'),
          TdCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                _MoreRow(
                  icon: PhosphorIconsRegular.sparkle,
                  label: 'AI Assistant',
                  onTap: () => _open(
                    context,
                    const ComingSoonScreen(title: 'AI Assistant'),
                  ),
                ),
                const Divider(height: 1, color: TdColors.hairline),
                _MoreRow(
                  icon: PhosphorIconsRegular.usersThree,
                  label: 'Batch Rosters',
                  onTap: () => _open(context, const BatchRostersScreen()),
                ),
                const Divider(height: 1, color: TdColors.hairline),
                _MoreRow(
                  icon: PhosphorIconsRegular.qrCode,
                  label: 'Blank OMR Sheet',
                  onTap: () => _open(context, const BlankOmrScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: TdSpace.lg),
          const _SectionLabel('Account & App'),
          TdCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                _MoreRow(
                  icon: PhosphorIconsRegular.creditCard,
                  label: 'Plan & Billing',
                  onTap: () => _open(
                    context,
                    const ComingSoonScreen(title: 'Plan & Billing'),
                  ),
                ),
                const Divider(height: 1, color: TdColors.hairline),
                _MoreRow(
                  icon: PhosphorIconsRegular.gear,
                  label: 'Settings',
                  onTap: () => _open(context, const SettingsScreen()),
                ),
                const Divider(height: 1, color: TdColors.hairline),
                _MoreRow(
                  icon: PhosphorIconsRegular.question,
                  label: 'Help & Support',
                  onTap: () => _open(
                    context,
                    const ComingSoonScreen(title: 'Help & Support'),
                  ),
                ),
                const Divider(height: 1, color: TdColors.hairline),
                _MoreRow(
                  icon: PhosphorIconsRegular.signOut,
                  label: 'Sign Out',
                  destructive: true,
                  onTap: () => _confirmSignOut(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: TdSpace.sm, left: TdSpace.xs),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: TdColors.textSecondary,
        ),
      ),
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final Color color = destructive ? TdColors.destructive : TdColors.emerald;
    return ListTile(
      leading: PhosphorIcon(icon, color: color),
      title: Text(
        label,
        style: TextStyle(
          color: destructive ? TdColors.destructive : TdColors.textPrimary,
        ),
      ),
      trailing: const PhosphorIcon(
        PhosphorIconsRegular.caretRight,
        color: TdColors.textSecondary,
      ),
      onTap: onTap,
    );
  }
}
