// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/design_tokens.dart';
import '../../widgets/td_ui.dart';

/// Placeholder page for tools that are not built in this release.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(TdSpace.lg),
          child: TdCard(
            child: Text(
              '$title is not available in this build yet.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: TdColors.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}
