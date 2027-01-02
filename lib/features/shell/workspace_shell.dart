// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/local_records.dart';
import '../../data/paper_document_store.dart';
import '../../data/omr_batch_store.dart';
import '../../roster/om_roster.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../home/home_tab.dart';
import '../omr_scan/batch_summary_screen.dart';
import '../omr_scan/scan_screen.dart';
import '../paper/new_paper_screen.dart';
import '../more/more_tab.dart';
import '../papers/papers_tab.dart';
import '../results/results_tab.dart';

/// Four-tab shell: Home · Papers · Results · More.
/// Bottom bar on phones; slim left rail past 900px (Windows).
class WorkspaceShell extends StatefulWidget {
  const WorkspaceShell({
    this.papers = const PrefsPaperStore(),
    this.documents = const PrefsPaperDocumentStore(),
    this.exams = const PrefsExamStore(),
    this.omrStore = const PrefsOmrBatchStore(),
    this.rosters = const PrefsRosterStore(),
    super.key,
  });

  final PaperStore papers;
  final PaperDocumentStore documents;
  final ExamStore exams;
  final OmrBatchStore omrStore;
  final RosterStore rosters;

  @override
  State<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends State<WorkspaceShell> {
  static const int _homeIndex = 0;
  static const int _papersIndex = 1;
  static const int _resultsIndex = 2;

  int _index = _homeIndex;
  int _visitToken = 0;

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

  void _select(int i) {
    setState(() {
      _index = i;
      if (i == _papersIndex || i == _resultsIndex) {
        _visitToken += 1;
      }
    });
  }

  Future<void> _openNewPaper() async {
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext _) => NewPaperScreen(
          papers: widget.papers,
          documents: widget.documents,
        ),
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _visitToken += 1;
      });
    }
  }

  Future<void> _openScan() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => ScanScreen(
          store: widget.omrStore,
          rosters: widget.rosters,
        ),
      ),
    );
    if (mounted) {
      setState(() {
        _visitToken += 1;
      });
    }
  }

  Future<void> _openActiveSitting() async {
    final bool hasActive = (await widget.omrStore.loadActive()) != null;
    if (!mounted) {
      return;
    }
    if (!hasActive) {
      showTdMessage(context, 'Open Scan OMR to review unclear sheets');
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => BatchSummaryScreen(
          store: widget.omrStore,
          rosters: widget.rosters,
        ),
      ),
    );
    if (mounted) {
      setState(() {
        _visitToken += 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool wide =
        MediaQuery.sizeOf(context).width >= TdBreakpoints.railMinWidth;
    final Widget body = IndexedStack(
      index: _index,
      children: <Widget>[
        HomeTab(
          papers: widget.papers,
          refreshToken: _visitToken,
          onOpenPapers: () => _select(_papersIndex),
          onNewPaper: _openNewPaper,
          onScanOmr: _openScan,
        ),
        PapersTab(
          papers: widget.papers,
          documents: widget.documents,
          refreshToken: _visitToken,
          onNewPaper: _openNewPaper,
          onScanOmr: _openScan,
        ),
        ResultsTab(
          exams: widget.exams,
          refreshToken: _visitToken,
          onReviewUnclear: _openActiveSitting,
        ),
        const MoreTab(),
      ],
    );

    if (wide) {
      return Scaffold(
        body: Row(
          children: <Widget>[
            NavigationRail(
              backgroundColor: TdColors.surface,
              selectedIndex: _index,
              onDestinationSelected: _select,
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
        onDestinationSelected: _select,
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
