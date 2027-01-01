// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../features/shell/workspace_shell.dart';
import '../theme/design_tokens.dart';

class PathdanApp extends StatelessWidget {
  const PathdanApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: TdColors.emerald,
      primary: TdColors.emerald,
      surface: TdColors.surface,
    );
    return MaterialApp(
      title: 'পাঠদান',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: TdColors.scaffold,
        fontFamily: 'HindSiliguri',
        appBarTheme: const AppBarTheme(
          backgroundColor: TdColors.scaffold,
          foregroundColor: TdColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: const CardThemeData(
          color: TdColors.surface,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: const WorkspaceShell(),
    );
  }
}
