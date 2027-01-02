// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/local_records.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';

/// Results tab: 3-stat card, review CTA, and Exam History.
/// Every load ends in a state (data, empty, or error). It never spins forever.
class ResultsTab extends StatefulWidget {
  const ResultsTab({
    required this.exams,
    required this.refreshToken,
    this.onReviewUnclear,
    super.key,
  });

  final ExamStore exams;

  /// Opens the active sitting's summary so its unclear sheets can be fixed.
  final VoidCallback? onReviewUnclear;

  /// Bumped by the shell on every visit to this tab.
  final int refreshToken;

  @override
  State<ResultsTab> createState() => _ResultsTabState();
}

class _ResultsTabState extends State<ResultsTab> {
  List<ExamRecord> _records = const <ExamRecord>[];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant ResultsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final List<ExamRecord> rows = await widget.exams.loadExams();
      if (!mounted) {
        return;
      }
      setState(() {
        _records = rows;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _failed = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(TdSpace.md),
          children: <Widget>[
            const TdText(
              'Results',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: TdColors.textPrimary,
              ),
            ),
            const SizedBox(height: TdSpace.md),
            ..._buildBody(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBody() {
    if (_loading) {
      return const <Widget>[
        Padding(
          padding: EdgeInsets.all(TdSpace.lg),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_failed) {
      return <Widget>[_ErrorCard(onRetry: () => _load())];
    }
    final ExamStats stats = ExamStats.from(_records);
    return <Widget>[
      _StatsCard(stats: stats),
      if (stats.flagged > 0) ...<Widget>[
        const SizedBox(height: TdSpace.md),
        _ReviewCta(count: stats.flagged, onTap: widget.onReviewUnclear),
      ],
      const SizedBox(height: TdSpace.lg),
      const TdText(
        'Exam History',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: TdColors.textPrimary,
        ),
      ),
      const SizedBox(height: TdSpace.sm),
      ..._historyWidgets(),
    ];
  }

  List<Widget> _historyWidgets() {
    if (_records.isEmpty) {
      return const <Widget>[
        TdCard(
          child: TdEmptyState(
            message: 'No graded exams yet. Scanned sheets appear here.',
          ),
        ),
      ];
    }
    return <Widget>[
      for (final ExamRecord r in _records)
        Padding(
          padding: const EdgeInsets.only(bottom: TdSpace.sm),
          child: _ExamCard(record: r),
        ),
    ];
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return TdCard(
      child: Column(
        children: <Widget>[
          const PhosphorIcon(
            PhosphorIconsRegular.warningCircle,
            color: TdColors.destructive,
          ),
          const SizedBox(height: TdSpace.sm),
          const TdText(
            'Could not load results.',
            style: TextStyle(color: TdColors.textPrimary),
          ),
          TextButton(onPressed: onRetry, child: const TdText('Try again')),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});

  final ExamStats stats;

  @override
  Widget build(BuildContext context) {
    return TdCard(
      child: Row(
        children: <Widget>[
          _Stat(label: 'Graded', value: '${stats.graded}'),
          _Stat(label: 'Avg Score', value: '${stats.averageScore}%'),
          _Stat(label: 'Flagged', value: '${stats.flagged}'),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: <Widget>[
          TdText(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: TdColors.emerald,
            ),
          ),
          const SizedBox(height: TdSpace.xs),
          TdText(
            label,
            style: const TextStyle(color: TdColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Amber call to action. It is not the emerald primary, so a screen keeps
/// one solid emerald button.
void _showHint(BuildContext context) {
  showTdMessage(context, 'Open Scan OMR to review unclear sheets');
}

class _ReviewCta extends StatelessWidget {
  const _ReviewCta({required this.count, required this.onTap});

  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TdColors.reviewCta,
      borderRadius: BorderRadius.circular(TdRadius.control),
      child: InkWell(
        borderRadius: BorderRadius.circular(TdRadius.control),
        onTap: onTap ?? () => _showHint(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TdSpace.md,
            vertical: TdSpace.md,
          ),
          child: Row(
            children: <Widget>[
              const PhosphorIcon(
                PhosphorIconsRegular.warning,
                color: TdColors.reviewInk,
              ),
              const SizedBox(width: TdSpace.sm),
              Expanded(
                child: TdText(
                  'Review $count unclear',
                  style: const TextStyle(
                    color: TdColors.reviewInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.record});

  final ExamRecord record;

  @override
  Widget build(BuildContext context) {
    return TdCard(
      child: Row(
        children: <Widget>[
          Expanded(
            child: TdText(
              record.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: TdColors.textPrimary),
            ),
          ),
          TdText(
            '${record.scorePercent}%',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: TdColors.emerald,
            ),
          ),
        ],
      ),
    );
  }
}
