// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

/// Shows a short, flat feedback message. Never call after an await without a
/// mounted check.
void showTdMessage(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: TdColors.emerald,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Centered, calm empty-state card used by list screens.
class TdEmptyState extends StatelessWidget {
  const TdEmptyState({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TdSpace.lg),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: TdColors.textSecondary),
      ),
    );
  }
}
