// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/localization.dart';
import '../../roster/om_roster.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';

/// Opens the Paste List sheet. Resolves to the parsed report when the user
/// imports, or null when cancelled. Rolls in [existingRolls] count as
/// duplicates and are not imported again.
Future<RosterParseReport?> showPasteRosterSheet(
  BuildContext context, {
  required Set<String> existingRolls,
}) {
  return showModalBottomSheet<RosterParseReport>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: TdColors.surface,
    builder: (BuildContext _) =>
        _PasteRosterSheet(existingRolls: existingRolls),
  );
}

class _PasteRosterSheet extends StatefulWidget {
  const _PasteRosterSheet({required this.existingRolls});

  final Set<String> existingRolls;

  @override
  State<_PasteRosterSheet> createState() => _PasteRosterSheetState();
}

class _PasteRosterSheetState extends State<_PasteRosterSheet> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Lifting the keyboard shrinks the viewInsets, so the fields above stay
    // reachable and the import button never hides behind the keyboard.
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final RosterParseReport report = parseRosterText(
      _text.text,
      existingRolls: widget.existingRolls,
    );
    final int count = report.entries.length;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        TdSpace.md,
        0,
        TdSpace.md,
        TdSpace.md + keyboard,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const TdText(
              'Paste List',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: TdColors.textPrimary,
              ),
            ),
            const SizedBox(height: TdSpace.xs),
            const TdText(
              'One student per line: 101,Rahim · 101 (tab) Rahim · '
              '101 - Rahim · 101 Rahim. Bengali digits are accepted.',
              style: TextStyle(color: TdColors.textSecondary),
            ),
            const SizedBox(height: TdSpace.sm),
            TextField(
              controller: _text,
              minLines: 6,
              maxLines: 12,
              keyboardType: TextInputType.multiline,
              onChanged: (String _) => setState(() {}),
              decoration: InputDecoration(
                hintText: context.tr('Roll, name — one per line'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: TdSpace.sm),
            TdText(
              '$count new · ${report.duplicates} duplicate · '
              '${report.invalid} invalid · ${report.skippedHeader} header',
              style: const TextStyle(color: TdColors.textSecondary),
            ),
            const SizedBox(height: TdSpace.md),
            TdPrimaryButton(
              label: 'Import $count',
              onPressed:
                  count == 0 ? null : () => Navigator.of(context).pop(report),
            ),
            const SizedBox(height: TdSpace.sm),
            TdSecondaryButton(
              label: 'Cancel',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
