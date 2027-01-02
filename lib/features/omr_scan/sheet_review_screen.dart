import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/omr_batch_store.dart';
import '../../omr/omr_batch.dart';
import '../../omr/omr_report.dart';
import '../../roster/om_roster.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_top_bar.dart';
import '../../widgets/td_ui.dart';
import 'scan_common.dart';
import 'sheet_preview.dart';

/// Sheet Review: fix the unclear roll digits and answers on one sheet, then
/// move to the next unclear sheet or finish.
class SheetReviewScreen extends StatefulWidget {
  const SheetReviewScreen({
    required this.sheetId,
    this.store = const PrefsOmrBatchStore(),
    this.rosters = const PrefsRosterStore(),
    super.key,
  });

  final String sheetId;
  final OmrBatchStore store;
  final RosterStore rosters;

  @override
  State<SheetReviewScreen> createState() => _SheetReviewScreenState();
}

class _SheetReviewScreenState extends State<SheetReviewScreen> {
  OmBatchSession? _session;
  ScannedSheet? _sheet;
  List<OmRoster> _rosters = <OmRoster>[];
  List<String> _rollDraft = <String>[];
  List<String> _answerDraft = <String>[];
  int? _selectedBox;
  int? _selectedQuestion;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final OmBatchSession? s = await widget.store.loadActive();
    final List<OmRoster> rosters = await loadRostersSafe(widget.rosters);
    final ScannedSheet? sheet = s?.sheetById(widget.sheetId);
    if (!mounted) {
      return;
    }
    setState(() {
      _session = s;
      _rosters = rosters;
      _loading = false;
      _applySheet(sheet);
    });
  }

  /// Resets the drafts to [sheet]. Keeps the screen usable if it is gone.
  void _applySheet(ScannedSheet? sheet) {
    _sheet = sheet;
    _rollDraft = rollCells(sheet?.roll ?? '');
    _answerDraft = (sheet?.answers ?? '').split('');
    _selectedBox = null;
    _selectedQuestion = null;
  }

  bool get _rollChanged =>
      _rollDraft.join().replaceAll('-', '') != (_sheet?.roll ?? '');

  /// First other sheet that still needs review, in scan order.
  ScannedSheet? _nextUnclear() {
    final OmBatchSession? s = _session;
    if (s == null) {
      return null;
    }
    for (final ScannedSheet sheet in s.unclearSheets) {
      if (sheet.id != widget.sheetId) {
        return sheet;
      }
    }
    return null;
  }

  /// Writes the drafts into the active sitting and the Results archive.
  Future<void> _persist() async {
    final OmBatchSession? s = _session;
    final ScannedSheet? sheet = _sheet;
    if (s == null || sheet == null || _saving) {
      return;
    }
    setState(() => _saving = true);
    final ScannedSheet updated = sheet.copyWith(
      roll: _rollDraft.join().replaceAll('-', ''),
      answers: _answerDraft.join(),
      reviewed: true,
    );
    final OmBatchSession next = s.replacingSheet(updated);
    await widget.store.saveActive(next);
    await widget.store.archive(next);
    if (!mounted) {
      return;
    }
    setState(() {
      _saving = false;
      _session = next;
      _applySheet(updated);
    });
  }

  Future<void> _saveRoll() async {
    await _persist();
    if (mounted) {
      showTdMessage(context, 'Roll saved');
    }
  }

  Future<void> _nextOrDone() async {
    final ScannedSheet? next = _nextUnclear();
    await _persist();
    if (!mounted) {
      return;
    }
    if (next == null) {
      Navigator.of(context).pop(true);
      return;
    }
    await Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => SheetReviewScreen(
          sheetId: next.id,
          store: widget.store,
          rosters: widget.rosters,
        ),
      ),
    );
  }

  void _pressKey(String key) {
    final int? box = _selectedBox;
    if (box == null) {
      return;
    }
    setState(() {
      _rollDraft[box] = key;
      _selectedBox = box < _rollDraft.length - 1 ? box + 1 : box;
    });
  }

  void _chooseAnswer(String letter) {
    final int? q = _selectedQuestion;
    if (q == null) {
      return;
    }
    setState(() => _answerDraft[q] = letter);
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
    final ScannedSheet? sheet = _sheet;
    if (s == null || sheet == null) {
      return Scaffold(
        backgroundColor: TdColors.scaffold,
        appBar: AppBar(title: const TdText('Sheet Review')),
        body: const Center(
          child: TdText(
            'This sheet is no longer in the sitting.',
            style: TextStyle(color: TdColors.textSecondary),
          ),
        ),
      );
    }
    final OmRoster? roster = rosterById(_rosters, s.rosterId);
    final String name = rosterNameFor(roster, sheet.roll);
    final bool hasNext = _nextUnclear() != null;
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
              title: name.isEmpty ? 'Roll ${sheet.roll}' : name,
              subtitle: sittingSubtitle(s),
              trailing: TdPill(
                label: '${s.unclearSheetCount} of ${s.scanned} unclear',
                ink: TdColors.reviewInk,
                fill: TdColors.reviewFill,
              ),
            ),
            _ProgressBlock(session: s),
            const SizedBox(height: TdSpace.md),
            SheetPreview(
              roll: _rollDraft,
              setLetter: sheet.setLetter.isEmpty ? '-' : sheet.setLetter,
              answers: _answerDraft,
              keyLetters: s.answerKey,
            ),
            const SizedBox(height: TdSpace.sm),
            const GradeLegend(),
            const SizedBox(height: TdSpace.lg),
            _IdentityBlock(
              cells: _rollDraft,
              selected: _selectedBox,
              changed: _rollChanged,
              onSelect: (int i) => setState(() => _selectedBox = i),
              onKey: _pressKey,
              onSave: _saving ? null : _saveRoll,
            ),
            const SizedBox(height: TdSpace.lg),
            _QuestionGrid(
              answers: _answerDraft,
              keyLetters: s.answerKey,
              selected: _selectedQuestion,
              onSelect: (int q) => setState(() => _selectedQuestion = q),
              onChoose: _chooseAnswer,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(TdSpace.md),
          child: SizedBox(
            width: double.infinity,
            child: TdPrimaryButton(
              label: _ctaLabel(hasNext, _saving),
              onPressed: _saving ? null : _nextOrDone,
            ),
          ),
        ),
      ),
    );
  }
}

/// Label for the bottom action: saving, more unclear sheets, or finished.
String _ctaLabel(bool hasNext, bool saving) {
  if (saving) {
    return 'Saving…';
  }
  return hasNext ? 'Next Unclear →' : 'Done ✓';
}

class _ProgressBlock extends StatelessWidget {
  const _ProgressBlock({required this.session});

  final OmBatchSession session;

  @override
  Widget build(BuildContext context) {
    final int total = session.scanned;
    final int checked = total - session.unclearSheetCount;
    final double value = total == 0 ? 0 : checked / total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: TdText(
                'Review Grading',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: TdColors.textPrimary,
                ),
              ),
            ),
            TdText(
              '$checked of $total checked',
              style: const TextStyle(color: TdColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: TdSpace.xs),
        LinearProgressIndicator(
          value: value,
          minHeight: 6,
          color: TdColors.emerald,
          backgroundColor: TdColors.hairline,
          borderRadius: BorderRadius.circular(TdRadius.pill),
        ),
      ],
    );
  }
}

/// One row of ten roll boxes, then an inline keypad: digits 0–9 and
/// Unreadable. Save stays disabled until a box changes.
class _IdentityBlock extends StatelessWidget {
  const _IdentityBlock({
    required this.cells,
    required this.selected,
    required this.changed,
    required this.onSelect,
    required this.onKey,
    required this.onSave,
  });

  final List<String> cells;
  final int? selected;
  final bool changed;
  final ValueChanged<int> onSelect;
  final ValueChanged<String> onKey;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return TdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const TdText(
            'Roll number',
            style: TextStyle(color: TdColors.textSecondary),
          ),
          const SizedBox(height: TdSpace.sm),
          Row(
            children: <Widget>[
              for (int i = 0; i < cells.length; i++) ...<Widget>[
                Expanded(
                  child: _RollBox(
                    key: ValueKey<String>('roll-$i'),
                    text: cells[i],
                    selected: selected == i,
                    onTap: () => onSelect(i),
                  ),
                ),
                if (i < cells.length - 1) const SizedBox(width: 4),
              ],
            ],
          ),
          const SizedBox(height: TdSpace.md),
          Wrap(
            spacing: TdSpace.xs,
            runSpacing: TdSpace.xs,
            children: <Widget>[
              for (int d = 0; d <= 9; d++)
                _KeyButton(
                  label: '$d',
                  enabled: selected != null,
                  onTap: () => onKey('$d'),
                ),
              _KeyButton(
                label: 'Unreadable',
                enabled: selected != null,
                wide: true,
                onTap: () => onKey('?'),
              ),
            ],
          ),
          const SizedBox(height: TdSpace.sm),
          Align(
            alignment: Alignment.centerRight,
            child: TdSecondaryButton(
              label: 'Save roll',
              onPressed: changed ? onSave : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _RollBox extends StatelessWidget {
  const _RollBox({
    super.key,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool unclear = text == '?';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: unclear ? TdColors.reviewFill : TdColors.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected
                ? TdColors.emerald
                : (unclear ? TdColors.gradeReview : TdColors.hairline),
            width: selected ? 2 : 1,
          ),
        ),
        child: SizedBox(
          height: 40,
          child: Center(
            child: TdText(
              text,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: unclear ? TdColors.gradeReview : TdColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.enabled,
    required this.onTap,
    this.wide = false,
  });

  final String label;
  final bool enabled;
  final bool wide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: enabled ? onTap : null,
      style: OutlinedButton.styleFrom(
        minimumSize: Size(wide ? 110 : 44, 40),
        padding: EdgeInsets.zero,
        foregroundColor: TdColors.emerald,
      ),
      child: TdText(label),
    );
  }
}

/// Horizontal, left-to-right grid of questions. Tap a question to pick its
/// answer from the row of choices that opens below.
class _QuestionGrid extends StatelessWidget {
  const _QuestionGrid({
    required this.answers,
    required this.keyLetters,
    required this.selected,
    required this.onSelect,
    required this.onChoose,
  });

  final List<String> answers;
  final String keyLetters;
  final int? selected;
  final ValueChanged<int> onSelect;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    return TdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const TdText(
            'Answers',
            style: TextStyle(color: TdColors.textSecondary),
          ),
          const SizedBox(height: TdSpace.sm),
          SizedBox(
            height: 64,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: answers.length,
              itemBuilder: (BuildContext context, int q) {
                final String keyLetter =
                    q < keyLetters.length ? keyLetters[q] : '';
                final GradeStyle style = GradeStyle.of(
                  gradeAnswer(answers[q], keyLetter),
                );
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () => onSelect(q),
                    child: SizedBox(
                      width: 40,
                      child: Column(
                        children: <Widget>[
                          TdText(
                            'Q${q + 1}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: TdColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: style.fill,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: selected == q
                                    ? TdColors.emerald
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: SizedBox(
                              width: 36,
                              height: 32,
                              child: Center(
                                child: TdText(
                                  answers[q] == '-' ? '–' : answers[q],
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: style.ink,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (selected != null) ...<Widget>[
            const SizedBox(height: TdSpace.sm),
            TdText(
              'Q${selected! + 1}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: TdColors.textPrimary,
              ),
            ),
            const SizedBox(height: TdSpace.xs),
            Wrap(
              spacing: TdSpace.xs,
              children: <Widget>[
                for (final String c in <String>['A', 'B', 'C', 'D', '-', '?'])
                  OutlinedButton(
                    onPressed: () => onChoose(c),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(44, 40),
                      foregroundColor: TdColors.emerald,
                    ),
                    child: TdText(c == '-' ? 'Blank' : c),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
