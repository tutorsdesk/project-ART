// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../theme/design_tokens.dart';
import '../../widgets/td_ui.dart';

/// Four-tab shell: Home · Papers · Results · More.
/// Bottom bar on phones; slim left rail past 900px (Windows).
class WorkspaceShell extends StatefulWidget {
  const WorkspaceShell({super.key});

  @override
  State<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends State<WorkspaceShell> {
  int _index = 0;

  static const List<_TabSpec> _tabs = <_TabSpec>[
    _TabSpec(
        'Home', 'হোম', PhosphorIconsRegular.house, PhosphorIconsFill.house),
    _TabSpec(
      'Papers',
      'প্রশ্নপত্র',
      PhosphorIconsRegular.files,
      PhosphorIconsFill.files,
    ),
    _TabSpec(
      'Results',
      'ফলাফল',
      PhosphorIconsRegular.chartBar,
      PhosphorIconsFill.chartBar,
    ),
    _TabSpec(
      'More',
      'আরও',
      PhosphorIconsRegular.dotsThree,
      PhosphorIconsFill.dotsThree,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bool wide =
        MediaQuery.sizeOf(context).width >= TdBreakpoints.railMinWidth;
    final Widget body = IndexedStack(
      index: _index,
      children: const <Widget>[
        _PlaceholderPage(title: 'Home'),
        _PlaceholderPage(title: 'Papers'),
        _PlaceholderPage(title: 'Results'),
        _PlaceholderPage(title: 'More'),
      ],
    );

    if (wide) {
      return Scaffold(
        body: Row(
          children: <Widget>[
            NavigationRail(
              backgroundColor: TdColors.surface,
              selectedIndex: _index,
              onDestinationSelected: (int i) => setState(() => _index = i),
              labelType: NavigationRailLabelType.all,
              destinations: <NavigationRailDestination>[
                for (final _TabSpec t in _tabs)
                  NavigationRailDestination(
                    icon: PhosphorIcon(t.icon),
                    selectedIcon: PhosphorIcon(t.activeIcon),
                    label: Text(t.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1, color: TdColors.hairline),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        backgroundColor: TdColors.surface,
        indicatorColor: TdColors.mint,
        selectedIndex: _index,
        onDestinationSelected: (int i) => setState(() => _index = i),
        destinations: <NavigationDestination>[
          for (final _TabSpec t in _tabs)
            NavigationDestination(
              icon: PhosphorIcon(t.icon),
              selectedIcon: PhosphorIcon(t.activeIcon, color: TdColors.emerald),
              label: t.label,
            ),
        ],
      ),
    );
  }
}

class _TabSpec {
  const _TabSpec(this.label, this.labelBn, this.icon, this.activeIcon);

  final String label;
  final String labelBn;
  final IconData icon;
  final IconData activeIcon;
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(TdSpace.lg),
          child: TdCard(
            child: Text(
              title,
              style: const TextStyle(color: TdColors.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}
