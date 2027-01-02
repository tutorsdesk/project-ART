import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../../omr/omr_batch.dart';
import '../../omr/omr_report.dart';
import '../../omr/omr_results_pdf.dart';
import '../../roster/om_roster.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';

/// Share Results modal: WhatsApp preview, an "Include all students" toggle,
/// Copy Text, and Share. Share sends the results PDF, because it works the
/// same on Android and Windows.
Future<void> showShareResultsSheet(
  BuildContext context, {
  required OmBatchSession session,
  required OmRoster? roster,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TdColors.surface,
    builder: (BuildContext _) => _ShareResultsBody(
      session: session,
      roster: roster,
    ),
  );
}

class _ShareResultsBody extends StatefulWidget {
  const _ShareResultsBody({required this.session, required this.roster});

  final OmBatchSession session;
  final OmRoster? roster;

  @override
  State<_ShareResultsBody> createState() => _ShareResultsBodyState();
}

class _ShareResultsBodyState extends State<_ShareResultsBody> {
  bool _includeAll = false;
  bool _busy = false;

  String get _text => buildWhatsAppReport(
        widget.session,
        roster: widget.roster,
        includeAllStudents: _includeAll,
      );

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _text));
    if (!mounted) {
      return;
    }
    showTdMessage(context, 'Copied. Paste it into WhatsApp.');
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final bytes = await buildResultsPdf(
        widget.session,
        roster: widget.roster,
      );
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'results_${widget.session.questionCount}q.pdf',
      );
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not share the results. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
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
            const TdText(
              'Share results',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: TdColors.textPrimary,
              ),
            ),
            const SizedBox(height: TdSpace.md),
            Container(
              key: const Key('share-preview'),
              constraints: const BoxConstraints(maxHeight: 260),
              padding: const EdgeInsets.all(TdSpace.md),
              decoration: BoxDecoration(
                color: TdColors.scaffold,
                borderRadius: BorderRadius.circular(TdRadius.control),
              ),
              child: SingleChildScrollView(
                child: TdText(
                  _text,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: TdColors.textPrimary,
                  ),
                ),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const TdText('Include all students'),
              value: _includeAll,
              activeThumbColor: TdColors.emerald,
              onChanged: (bool v) => setState(() => _includeAll = v),
            ),
            const SizedBox(height: TdSpace.sm),
            Row(
              children: <Widget>[
                Expanded(
                  child: TdSecondaryButton(
                    label: 'Copy Text',
                    onPressed: _copy,
                  ),
                ),
                const SizedBox(width: TdSpace.sm),
                Expanded(
                  child: TdPrimaryButton(
                    label: _busy ? 'Preparing…' : 'Share',
                    onPressed: _busy ? null : _share,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
