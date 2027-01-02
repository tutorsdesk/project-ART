import 'package:flutter/material.dart';

import '../../core/localization.dart';
import '../../omr/omr_batch.dart';
import '../../roster/om_roster.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';
import 'scan_common.dart';

/// Fields the teacher fills in to open a sitting, or to edit one.
/// Returns the new sitting, or null on cancel.
Future<OmBatchSession?> showSittingSetup(
  BuildContext context, {
  required List<OmRoster> rosters,
  OmBatchSession? existing,
}) {
  return showModalBottomSheet<OmBatchSession>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TdColors.surface,
    builder: (BuildContext _) => _SittingSetupForm(
      rosters: rosters,
      existing: existing,
    ),
  );
}

class _SittingSetupForm extends StatefulWidget {
  const _SittingSetupForm({required this.rosters, this.existing});

  final List<OmRoster> rosters;
  final OmBatchSession? existing;

  @override
  State<_SittingSetupForm> createState() => _SittingSetupFormState();
}

class _SittingSetupFormState extends State<_SittingSetupForm> {
  late final TextEditingController _title;
  late final TextEditingController _key;
  late int _count;
  late String _rosterId;
  String? _error;

  @override
  void initState() {
    super.initState();
    final OmBatchSession? e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _key = TextEditingController(text: e?.answerKey ?? '');
    _count = e?.questionCount ?? 30;
    _rosterId = e?.rosterId ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _key.dispose();
    super.dispose();
  }

  bool get _countLocked => (widget.existing?.sheets.length ?? 0) > 0;

  void _save() {
    final String title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Enter an exam title.');
      return;
    }
    final String? keyError = validateAnswerKey(_key.text, _count);
    if (keyError != null) {
      setState(() => _error = keyError);
      return;
    }
    final String rosterName = rosterById(widget.rosters, _rosterId)?.name ?? '';
    final OmBatchSession base = widget.existing ??
        OmBatchSession(
          id: newBatchId(),
          title: title,
          questionCount: _count,
          answerKey: '',
        );
    Navigator.of(context).pop(
      base.copyWith(
        title: title,
        questionCount: _count,
        answerKey: normalizeAnswerKey(_key.text),
        rosterId: _rosterId,
        rosterName: rosterName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets inset = MediaQuery.viewInsetsOf(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          TdSpace.md,
          TdSpace.md,
          TdSpace.md,
          TdSpace.md + inset.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TdText(
              widget.existing == null ? 'Start a sitting' : 'Edit sitting',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: TdColors.textPrimary,
              ),
            ),
            const SizedBox(height: TdSpace.md),
            TextField(
              controller: _title,
              decoration: InputDecoration(labelText: context.tr('Exam title')),
            ),
            const SizedBox(height: TdSpace.md),
            const TdText(
              'Questions',
              style: TextStyle(color: TdColors.textSecondary),
            ),
            const SizedBox(height: TdSpace.xs),
            Wrap(
              spacing: TdSpace.sm,
              children: <Widget>[
                for (final int n in kBatchQuestionCounts)
                  ChoiceChip(
                    label: TdText('${n}Q'),
                    selected: _count == n,
                    onSelected: _countLocked
                        ? null
                        : (bool on) {
                            if (on) {
                              setState(() => _count = n);
                            }
                          },
                  ),
              ],
            ),
            if (_countLocked)
              const Padding(
                padding: EdgeInsets.only(top: TdSpace.xs),
                child: TdText(
                  'Question count is fixed after the first sheet.',
                  style: TextStyle(
                    fontSize: 12,
                    color: TdColors.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: TdSpace.md),
            TextField(
              controller: _key,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Answer key ($_count letters, A–D)',
              ),
            ),
            const SizedBox(height: TdSpace.md),
            DropdownButtonFormField<String>(
              initialValue: _rosterId,
              decoration: InputDecoration(labelText: context.tr('Roster')),
              items: <DropdownMenuItem<String>>[
                const DropdownMenuItem<String>(
                  value: '',
                  child: TdText('No roster'),
                ),
                for (final OmRoster r in widget.rosters)
                  DropdownMenuItem<String>(
                    value: r.id,
                    child: TdText(r.name),
                  ),
              ],
              onChanged: (String? v) => setState(() => _rosterId = v ?? ''),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: TdSpace.sm),
              TdText(
                _error!,
                style: const TextStyle(color: TdColors.destructive),
              ),
            ],
            const SizedBox(height: TdSpace.lg),
            TdPrimaryButton(label: 'Save sitting', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
