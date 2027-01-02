// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/bengali_digits.dart';
import '../../core/localization.dart';
import '../../roster/om_roster.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';
import 'paste_roster_sheet.dart';

/// Edits one batch: paste a list, add, edit, and delete students.
class BatchEditorScreen extends StatefulWidget {
  const BatchEditorScreen({
    required this.store,
    required this.roster,
    super.key,
  });

  final RosterStore store;
  final OmRoster roster;

  @override
  State<BatchEditorScreen> createState() => _BatchEditorScreenState();
}

class _BatchEditorScreenState extends State<BatchEditorScreen> {
  late OmRoster _roster;

  @override
  void initState() {
    super.initState();
    _roster = widget.roster;
  }

  Future<void> _persist(OmRoster next) async {
    setState(() => _roster = next);
    try {
      await widget.store.saveRoster(next);
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not save the roster. Try again.');
      }
    }
  }

  Future<void> _paste() async {
    final RosterParseReport? report = await showPasteRosterSheet(
      context,
      existingRolls: <String>{
        for (final RosterEntry e in _roster.entries) e.roll,
      },
    );
    if (report == null || !mounted) {
      return;
    }
    await _persist(
      _roster.copyWith(
        entries: <RosterEntry>[..._roster.entries, ...report.entries],
      ),
    );
    if (mounted) {
      showTdMessage(
        context,
        'Added ${report.entries.length} · duplicates ${report.duplicates} · '
        'invalid ${report.invalid}',
      );
    }
  }

  Future<void> _editEntry({int? index}) async {
    final RosterEntry? current = index == null ? null : _roster.entries[index];
    final Set<String> taken = <String>{
      for (final RosterEntry e in _roster.entries) e.roll,
    };
    if (current != null) {
      taken.remove(current.roll);
    }
    final RosterEntry? result = await showDialog<RosterEntry>(
      context: context,
      builder: (BuildContext _) =>
          _EntryDialog(entry: current, takenRolls: taken),
    );
    if (result == null || !mounted) {
      return;
    }
    final List<RosterEntry> rows = List<RosterEntry>.of(_roster.entries);
    if (index == null) {
      rows.add(result);
    } else {
      rows[index] = result;
    }
    await _persist(_roster.copyWith(entries: rows));
  }

  Future<void> _deleteEntry(int index) async {
    final List<RosterEntry> rows = List<RosterEntry>.of(_roster.entries)
      ..removeAt(index);
    await _persist(_roster.copyWith(entries: rows));
  }

  Future<void> _deleteBatch() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const TdText('Delete batch?'),
        content: TdText('"${_roster.name}" and its students will be removed.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const TdText('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: TdColors.destructive),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const TdText('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    try {
      await widget.store.deleteRoster(_roster.id);
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not delete the batch. Try again.');
      }
      return;
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TdText(_roster.name),
        actions: <Widget>[
          IconButton(
            tooltip: context.tr('Delete batch'),
            onPressed: () => _deleteBatch(),
            icon: const PhosphorIcon(PhosphorIconsRegular.trash),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(TdSpace.md),
        children: <Widget>[
          TdText(
            '${_roster.entries.length} students',
            style: const TextStyle(color: TdColors.textSecondary),
          ),
          const SizedBox(height: TdSpace.sm),
          TdPrimaryButton(label: 'Paste List', onPressed: () => _paste()),
          const SizedBox(height: TdSpace.sm),
          TdSecondaryButton(
            label: 'Add student',
            onPressed: () => _editEntry(),
          ),
          const SizedBox(height: TdSpace.md),
          if (_roster.entries.isEmpty)
            const TdCard(
              child: TdEmptyState(
                message: 'No students yet. Paste a list or add one by hand.',
              ),
            )
          else
            for (int i = 0; i < _roster.entries.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: TdSpace.sm),
                child: _EntryRow(
                  entry: _roster.entries[i],
                  onEdit: () => _editEntry(index: i),
                  onDelete: () => _deleteEntry(i),
                ),
              ),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  final RosterEntry entry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return TdCard(
      padding: const EdgeInsets.symmetric(
        horizontal: TdSpace.md,
        vertical: TdSpace.xs,
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 64,
            child: TdText(
              entry.roll,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: TdColors.emerald,
              ),
            ),
          ),
          Expanded(
            child: TdText(
              entry.name.isEmpty ? '—' : entry.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: TdColors.textPrimary),
            ),
          ),
          IconButton(
            tooltip: context.tr('Edit student'),
            onPressed: onEdit,
            icon: const PhosphorIcon(
              PhosphorIconsRegular.pencilSimple,
              color: TdColors.textSecondary,
            ),
          ),
          IconButton(
            tooltip: context.tr('Delete student'),
            onPressed: onDelete,
            icon: const PhosphorIcon(
              PhosphorIconsRegular.trash,
              color: TdColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryDialog extends StatefulWidget {
  const _EntryDialog({required this.entry, required this.takenRolls});

  final RosterEntry? entry;
  final Set<String> takenRolls;

  @override
  State<_EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<_EntryDialog> {
  late final TextEditingController _roll = TextEditingController(
    text: widget.entry?.roll ?? '',
  );
  late final TextEditingController _name = TextEditingController(
    text: widget.entry?.name ?? '',
  );
  String? _error;

  @override
  void dispose() {
    _roll.dispose();
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final String roll = normalizeRoll(bengaliDigitsToAscii(_roll.text));
    if (!RegExp(r'^\d+$').hasMatch(roll)) {
      setState(() => _error = 'Enter a roll number.');
      return;
    }
    if (widget.takenRolls.contains(roll)) {
      setState(() => _error = 'Roll $roll is already on this batch.');
      return;
    }
    Navigator.of(context).pop(
      RosterEntry(roll: roll, name: _name.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: TdText(widget.entry == null ? 'Add student' : 'Edit student'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _roll,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: context.tr('Roll'),
              errorText: _error,
            ),
          ),
          const SizedBox(height: TdSpace.sm),
          TextField(
            controller: _name,
            decoration: InputDecoration(labelText: context.tr('Name')),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const TdText('Cancel'),
        ),
        TextButton(onPressed: _save, child: const TdText('Save')),
      ],
    );
  }
}
