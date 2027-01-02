// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/localization.dart';
import '../../roster/om_roster.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';
import 'batch_editor_screen.dart';

/// Batch Rosters: one card per batch, plus a button to create a batch.
class BatchRostersScreen extends StatefulWidget {
  const BatchRostersScreen({
    this.store = const PrefsRosterStore(),
    super.key,
  });

  final RosterStore store;

  @override
  State<BatchRostersScreen> createState() => _BatchRostersScreenState();
}

class _BatchRostersScreenState extends State<BatchRostersScreen> {
  List<OmRoster> _rosters = const <OmRoster>[];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final List<OmRoster> rows = await widget.store.loadRosters();
      if (!mounted) {
        return;
      }
      setState(() {
        _rosters = rows;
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

  Future<void> _createBatch() async {
    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => const _BatchNameDialog(),
    );
    if (name == null || !mounted) {
      return;
    }
    final OmRoster roster = OmRoster(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
    );
    try {
      await widget.store.saveRoster(roster);
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not create the batch. Try again.');
      }
      return;
    }
    if (!mounted) {
      return;
    }
    await _open(roster);
  }

  Future<void> _open(OmRoster roster) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => BatchEditorScreen(
          store: widget.store,
          roster: roster,
        ),
      ),
    );
    if (mounted) {
      unawaited(_load());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TdText('Batch Rosters')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(TdSpace.md),
          children: <Widget>[
            TdPrimaryButton(
              label: 'New batch',
              onPressed: () => _createBatch(),
            ),
            const SizedBox(height: TdSpace.md),
            ..._body(),
          ],
        ),
      ),
    );
  }

  List<Widget> _body() {
    if (_loading) {
      return const <Widget>[
        Padding(
          padding: EdgeInsets.all(TdSpace.lg),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_failed) {
      return <Widget>[
        TdCard(
          child: Column(
            children: <Widget>[
              const TdText(
                'Could not load rosters.',
                style: TextStyle(color: TdColors.textSecondary),
              ),
              TextButton(
                onPressed: () => _load(),
                child: const TdText('Try again'),
              ),
            ],
          ),
        ),
      ];
    }
    if (_rosters.isEmpty) {
      return const <Widget>[
        TdCard(
          child: TdEmptyState(
            message: 'No batches yet. Create a batch, then paste a roll list.',
          ),
        ),
      ];
    }
    return <Widget>[
      for (final OmRoster r in _rosters)
        Padding(
          padding: const EdgeInsets.only(bottom: TdSpace.sm),
          child: TdCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const PhosphorIcon(
                PhosphorIconsRegular.usersThree,
                color: TdColors.emerald,
              ),
              title: TdText(r.name),
              subtitle: TdText('${r.entries.length} students'),
              trailing: const PhosphorIcon(
                PhosphorIconsRegular.caretRight,
                color: TdColors.textSecondary,
              ),
              onTap: () => _open(r),
            ),
          ),
        ),
    ];
  }
}

class _BatchNameDialog extends StatefulWidget {
  const _BatchNameDialog();

  @override
  State<_BatchNameDialog> createState() => _BatchNameDialogState();
}

class _BatchNameDialogState extends State<_BatchNameDialog> {
  final TextEditingController _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const TdText('New batch'),
      content: TextField(
        controller: _name,
        decoration: InputDecoration(
          labelText: context.tr('Batch name'),
          hintText: context.tr('e.g. Class 10 – Section A'),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const TdText('Cancel'),
        ),
        TextButton(
          onPressed: () {
            final String name = _name.text.trim();
            if (name.isNotEmpty) {
              Navigator.of(context).pop(name);
            }
          },
          child: const TdText('Create'),
        ),
      ],
    );
  }
}
