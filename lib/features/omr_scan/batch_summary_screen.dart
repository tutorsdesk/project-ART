import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:printing/printing.dart';

import '../../data/omr_batch_store.dart';
import '../../omr/omr_batch.dart';
import '../../omr/omr_report.dart';
import '../../omr/omr_results_pdf.dart';
import '../../roster/om_roster.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_top_bar.dart';
import '../../widgets/td_ui.dart';
import 'scan_common.dart';
import 'share_results_sheet.dart';
import 'sheet_review_screen.dart';

/// Batch Summary for the active sitting: stats, the unclear CTA, students,
/// absent list, and question miss rates. Share and Export stay pinned.
class BatchSummaryScreen extends StatefulWidget {
  const BatchSummaryScreen({
    this.store = const PrefsOmrBatchStore(),
    this.rosters = const PrefsRosterStore(),
    super.key,
  });

  final OmrBatchStore store;
  final RosterStore rosters;

  @override
  State<BatchSummaryScreen> createState() => _BatchSummaryScreenState();
}

class _BatchSummaryScreenState extends State<BatchSummaryScreen> {
  OmBatchSession? _session;
  List<OmRoster> _rosters = <OmRoster>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final OmBatchSession? s = await widget.store.loadActive();
    final List<OmRoster> rosters = await loadRostersSafe(widget.rosters);
    if (!mounted) {
      return;
    }
    setState(() {
      _session = s;
      _rosters = rosters;
      _loading = false;
    });
  }

  Future<void> _reviewFirstUnclear() async {
    final OmBatchSession? s = _session;
    if (s == null || s.unclearSheets.isEmpty) {
      return;
    }
    await _openReview(s.unclearSheets.first.id);
  }

  Future<void> _openReview(String sheetId) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext _) => SheetReviewScreen(
          sheetId: sheetId,
          store: widget.store,
          rosters: widget.rosters,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _load();
  }

  Future<void> _share(OmBatchSession s, OmRoster? roster) async {
    await showShareResultsSheet(context, session: s, roster: roster);
  }

  Future<void> _export(OmBatchSession s, OmRoster? roster) async {
    try {
      final bytes = await buildResultsPdf(s, roster: roster);
      await Printing.layoutPdf(
        name: 'results_${s.questionCount}q',
        onLayout: (_) async => bytes,
      );
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not export the PDF. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: TdColors.scaffold,
        body: Center(
          child: CircularProgressIndicator(color: TdColors.emerald),
        ),
      );
    }
    final OmBatchSession? s = _session;
    if (s == null) {
      return const Scaffold(
        backgroundColor: TdColors.scaffold,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              TdTopBar(title: 'Batch Summary'),
              Expanded(
                child: Center(
                  child: TdText(
                    'No active sitting. Scan a sheet to start one.',
                    style: TextStyle(color: TdColors.textSecondary),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final OmRoster? roster = rosterById(_rosters, s.rosterId);
    return Scaffold(
      backgroundColor: TdColors.scaffold,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            TdSpace.md,
            0,
            TdSpace.md,
            TdSpace.md,
          ),
          children: <Widget>[
            TdTopBar(
              title: 'Batch Summary',
              subtitle: sittingSubtitle(s),
            ),
            _StatCard(stats: BatchStats.of(s)),
            if (s.unclearSheetCount > 0) ...<Widget>[
              const SizedBox(height: TdSpace.md),
              _ReviewUnclearButton(
                count: s.unclearSheetCount,
                onPressed: _reviewFirstUnclear,
              ),
            ],
            const SizedBox(height: TdSpace.lg),
            _StudentsCard(
              session: s,
              roster: roster,
              onOpen: (String id) => _openReview(id),
            ),
            const SizedBox(height: TdSpace.lg),
            _MissRateCard(rows: questionMissRates(s)),
          ],
        ),
      ),
      bottomNavigationBar: _StickyActions(
        onShare: () => _share(s, roster),
        onExport: () => _export(s, roster),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.stats});

  final BatchStats stats;

  @override
  Widget build(BuildContext context) {
    return TdCard(
      child: Row(
        children: <Widget>[
          _Stat(label: 'Scanned', value: '${stats.scanned}'),
          _Stat(
            label: 'Avg Score',
            value: percentText(stats.averagePercent),
          ),
          _Stat(
            label: 'Unclear',
            value: '${stats.unclearSheets}',
            ink: stats.unclearSheets > 0
                ? TdColors.reviewInk
                : TdColors.textPrimary,
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.ink});

  final String label;
  final String value;
  final Color? ink;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: <Widget>[
          TdText(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: ink ?? TdColors.textPrimary,
            ),
          ),
          TdText(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: TdColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewUnclearButton extends StatelessWidget {
  const _ReviewUnclearButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: TdColors.reviewCta,
          foregroundColor: TdColors.reviewInk,
          minimumSize: const Size.fromHeight(48),
        ),
        icon: const PhosphorIcon(PhosphorIconsRegular.warning),
        label: TdText('Review $count unclear'),
      ),
    );
  }
}

class _StudentsCard extends StatelessWidget {
  const _StudentsCard({
    required this.session,
    required this.roster,
    required this.onOpen,
  });

  final OmBatchSession session;
  final OmRoster? roster;
  final void Function(String sheetId) onOpen;

  @override
  Widget build(BuildContext context) {
    final List<StudentResult> rows = studentResults(session, roster: roster);
    final List<RosterEntry> absent = absentStudents(session, roster);
    return TdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const TdText(
            'Students',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: TdColors.textPrimary,
            ),
          ),
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: TdSpace.sm),
              child: TdText(
                'No sheets scanned yet.',
                style: TextStyle(color: TdColors.textSecondary),
              ),
            ),
          for (int i = 0; i < rows.length; i++)
            _StudentRow(
              row: rows[i],
              onTap: () => onOpen(session.sheets[i].id),
            ),
          if (roster != null) ...<Widget>[
            const SizedBox(height: TdSpace.sm),
            TdText(
              'Absent (${absent.length})',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: TdColors.textSecondary,
              ),
            ),
            for (final RosterEntry e in absent)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: TdText(
                  e.name.isEmpty ? 'Roll ${e.roll}' : e.name,
                  style: const TextStyle(color: TdColors.textPrimary),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({required this.row, required this.onTap});

  final StudentResult row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String subtitle =
        row.inRoster ? 'Roll ${row.roll}' : 'Roll ${row.roll} · Not in roster';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TdSpace.sm),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  TdText(
                    row.name.isEmpty ? 'Roll ${row.roll}' : row.name,
                    style: const TextStyle(color: TdColors.textPrimary),
                  ),
                  TdText(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: TdColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (row.unclearCount > 0)
              const TdPill(
                label: 'Unclear',
                ink: TdColors.reviewInk,
                fill: TdColors.reviewFill,
              )
            else
              TdPill(
                label: percentText(row.percent),
                ink: TdColors.emerald,
                fill: TdColors.mint,
              ),
          ],
        ),
      ),
    );
  }
}

class _MissRateCard extends StatelessWidget {
  const _MissRateCard({required this.rows});

  final List<QuestionMiss> rows;

  @override
  Widget build(BuildContext context) {
    return TdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const TdText(
            'Question Miss Rate',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: TdColors.textPrimary,
            ),
          ),
          const SizedBox(height: TdSpace.xs),
          for (final QuestionMiss m in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: <Widget>[
                  Expanded(child: TdText('Q${m.number}')),
                  TdText(
                    '${m.missed} of ${m.total} wrong · ${m.percent}%',
                    style: const TextStyle(color: TdColors.textSecondary),
                  ),
                  if (m.overHalf) ...<Widget>[
                    const SizedBox(width: TdSpace.sm),
                    const TdPill(
                      label: '>50%',
                      ink: TdColors.destructive,
                      fill: TdColors.gradeWrongFill,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StickyActions extends StatelessWidget {
  const _StickyActions({required this.onShare, required this.onExport});

  final VoidCallback onShare;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: TdColors.surface,
        border: Border(top: BorderSide(color: TdColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(TdSpace.md),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TdSecondaryButton(
                  label: 'Export PDF',
                  onPressed: onExport,
                ),
              ),
              const SizedBox(width: TdSpace.sm),
              Expanded(
                child: TdPrimaryButton(
                  label: 'Share Summary',
                  onPressed: onShare,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
