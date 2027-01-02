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

/// Home: greeting, two hero cards, and the three most recent papers.
class HomeTab extends StatefulWidget {
  const HomeTab({
    required this.papers,
    required this.refreshToken,
    required this.onOpenPapers,
    required this.onNewPaper,
    required this.onScanOmr,
    super.key,
  });

  final PaperStore papers;

  /// Bumped by the shell after a paper is saved, so Recent stays current.
  final int refreshToken;
  final VoidCallback onOpenPapers;
  final VoidCallback onNewPaper;
  final VoidCallback onScanOmr;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  List<PaperSummary> _recent = const <PaperSummary>[];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant HomeTab oldWidget) {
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
      final List<PaperSummary> all = await widget.papers.loadPapers();
      if (!mounted) {
        return;
      }
      setState(() {
        _recent = all.take(3).toList();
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
            const _Greeting(),
            const SizedBox(height: TdSpace.lg),
            _HeroCard(
              label: 'New Paper',
              icon: PhosphorIconsRegular.filePlus,
              solid: true,
              onTap: widget.onNewPaper,
            ),
            const SizedBox(height: TdSpace.sm),
            _HeroCard(
              label: 'Scan OMR',
              icon: PhosphorIconsRegular.scan,
              solid: false,
              onTap: widget.onScanOmr,
            ),
            const SizedBox(height: TdSpace.lg),
            Row(
              children: <Widget>[
                const Expanded(
                  child: TdText(
                    'Recent',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: TdColors.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.onOpenPapers,
                  child: const TdText('See all'),
                ),
              ],
            ),
            _buildRecent(context),
          ],
        ),
      ),
    );
  }

  Widget _buildRecent(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(TdSpace.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_failed) {
      return TdCard(
        child: Column(
          children: <Widget>[
            const TdText(
              'Could not load recent papers.',
              style: TextStyle(color: TdColors.textSecondary),
            ),
            TextButton(
              onPressed: () => _load(),
              child: const TdText('Try again'),
            ),
          ],
        ),
      );
    }
    if (_recent.isEmpty) {
      return const TdCard(
        child: TdEmptyState(
          message: 'No papers yet. Tap New Paper to start your first one.',
        ),
      );
    }
    return Column(
      children: <Widget>[
        for (final PaperSummary paper in _recent)
          Padding(
            padding: const EdgeInsets.only(bottom: TdSpace.sm),
            child: TdCard(
              child: Row(
                children: <Widget>[
                  const PhosphorIcon(
                    PhosphorIconsRegular.files,
                    color: TdColors.emerald,
                  ),
                  const SizedBox(width: TdSpace.md),
                  Expanded(
                    child: TdText(
                      paper.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: TdColors.textPrimary),
                    ),
                  ),
                  TdText(
                    '${paper.questionCount} Q',
                    style: const TextStyle(color: TdColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TdText(
                'Welcome back',
                style: TextStyle(color: TdColors.textSecondary),
              ),
              TdText(
                'Teacher',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: TdColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        CircleAvatar(
          radius: 22,
          backgroundColor: TdColors.mint,
          child: PhosphorIcon(
            PhosphorIconsRegular.userCircle,
            color: TdColors.emerald,
          ),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.label,
    required this.icon,
    required this.solid,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool solid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color background = solid ? TdColors.emerald : TdColors.mint;
    final Color foreground = solid ? TdColors.surface : TdColors.emerald;
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(TdRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(TdRadius.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(TdSpace.lg),
          child: Row(
            children: <Widget>[
              PhosphorIcon(icon, color: foreground, size: 28),
              const SizedBox(width: TdSpace.md),
              Expanded(
                child: TdText(
                  label,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              PhosphorIcon(PhosphorIconsRegular.caretRight, color: foreground),
            ],
          ),
        ),
      ),
    );
  }
}
