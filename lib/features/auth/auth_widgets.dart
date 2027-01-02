// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/localization.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';
import '../shell/workspace_shell.dart';

/// Shared chrome for the sign-in family: flat scaffold, title block and a
/// back arrow when the screen was pushed. Keeps the auth screens identical.
class AuthFrame extends StatelessWidget {
  const AuthFrame({
    required this.title,
    required this.subtitle,
    required this.child,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool canPop = Navigator.of(context).canPop();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(TdSpace.lg),
          children: <Widget>[
            if (canPop)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: context.tr('Back'),
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const PhosphorIcon(
                    PhosphorIconsRegular.arrowLeft,
                    color: TdColors.emerald,
                  ),
                ),
              ),
            TdText(
              title,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: TdColors.textPrimary,
              ),
            ),
            const SizedBox(height: TdSpace.sm),
            TdText(
              subtitle,
              style: const TextStyle(color: TdColors.textSecondary),
            ),
            const SizedBox(height: TdSpace.lg),
            child,
          ],
        ),
      ),
    );
  }
}

/// Flat white input with a hairline border and an emerald focus ring.
InputDecoration tdInputDecoration(String label, {Widget? suffix}) {
  return InputDecoration(
    labelText: label,
    filled: true,
    fillColor: TdColors.surface,
    suffixIcon: suffix,
    border: _border(TdColors.hairline),
    enabledBorder: _border(TdColors.hairline),
    focusedBorder: _border(TdColors.emerald),
  );
}

OutlineInputBorder _border(Color color) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(TdRadius.control),
    borderSide: BorderSide(color: color),
  );
}

/// Inline error or confirmation text. Never a popup.
class AuthMessage extends StatelessWidget {
  const AuthMessage({required this.text, this.isError = true, super.key});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final Color color = isError ? TdColors.destructive : TdColors.emerald;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TdSpace.sm),
      child: TdText(text, style: TextStyle(color: color)),
    );
  }
}

/// The "or" divider between email sign-in and Google.
class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: <Widget>[
        Expanded(child: Divider(color: TdColors.hairline)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: TdSpace.sm),
          child: TdText('or', style: TextStyle(color: TdColors.textSecondary)),
        ),
        Expanded(child: Divider(color: TdColors.hairline)),
      ],
    );
  }
}

/// Replaces the whole stack with the four-tab workspace.
void openWorkspace(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext _) => const WorkspaceShell(),
    ),
    (Route<dynamic> _) => false,
  );
}
