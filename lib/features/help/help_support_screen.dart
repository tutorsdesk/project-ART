import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../services/support_info.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';

/// One frequently asked question and its answer.
final class HelpFaq {
  const HelpFaq(this.question, this.answer);

  final String question;
  final String answer;
}

/// FAQ entries. Every answer describes only what this build does.
const List<HelpFaq> kHelpFaqs = <HelpFaq>[
  HelpFaq(
    'Which SSC 2027 pattern does a paper use?',
    'Choose a subject in New Paper and the app fills in the MCQ, CQ and '
        'short-question counts from the SSC 2027 pattern table. You can '
        'change the counts before you create the paper.',
  ),
  HelpFaq(
    'How do I print pink drop-out OMR sheets?',
    'Open More, then Blank OMR Sheet. Pick the question count, then print '
        'the pink drop-out sheet in colour at actual size. Do not use '
        'fit-to-page.',
  ),
  HelpFaq(
    'Can I print a black-and-white copy instead?',
    'No. A black-and-white copy loses the pink drop-out printing, so the '
        'scanner cannot read the answer grid. Print each sheet in colour '
        'from the app.',
  ),
  HelpFaq(
    'How do I scan sheets well?',
    'Use even light, keep the sheet flat, and keep the whole sheet in the '
        'frame. Review any flagged sheet before you save the batch.',
  ),
  HelpFaq(
    'Does the app work offline?',
    'Papers, the editor, OMR printing and scanning use data on this device, '
        'so they work without internet. AI Assistant and Plan & Billing need '
        'a connected service, which this build does not have yet.',
  ),
  HelpFaq(
    'Are my papers and scans backed up?',
    'This build has no cloud backup and no file export. Papers, rosters and '
        'scans stay on this device, so do not clear app data or uninstall '
        'until you have saved what you need.',
  ),
];

/// Help & Support: FAQ accordions and a copyable support email row. There
/// is no live chat in this build.
class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TdText('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(TdSpace.md),
        children: <Widget>[
          const _SectionLabel('Frequently asked'),
          TdCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                for (int i = 0; i < kHelpFaqs.length; i++) ...<Widget>[
                  if (i > 0) const Divider(height: 1, color: TdColors.hairline),
                  _FaqItem(faq: kHelpFaqs[i]),
                ],
              ],
            ),
          ),
          const SizedBox(height: TdSpace.lg),
          const _SectionLabel('Contact'),
          const TdCard(
            padding: EdgeInsets.zero,
            child: _EmailRow(),
          ),
        ],
      ),
    );
  }
}

/// Expand or collapse one answer. The answer is only in the tree while open.
class _FaqItem extends StatefulWidget {
  const _FaqItem({required this.faq});

  final HelpFaq faq;

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: _open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(TdSpace.md),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TdText(
                      widget.faq.question,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: TdColors.textPrimary,
                      ),
                    ),
                  ),
                  PhosphorIcon(
                    _open
                        ? PhosphorIconsRegular.caretUp
                        : PhosphorIconsRegular.caretDown,
                    color: TdColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TdSpace.md,
                0,
                TdSpace.md,
                TdSpace.md,
              ),
              child: TdText(
                widget.faq.answer,
                style: const TextStyle(color: TdColors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

/// Copies the support address to the clipboard.
class _EmailRow extends StatelessWidget {
  const _EmailRow();

  Future<void> _copy(BuildContext context) async {
    try {
      await Clipboard.setData(const ClipboardData(text: kSupportEmail));
    } on Object {
      if (context.mounted) {
        showTdMessage(context, 'Could not copy. Select the address instead.');
      }
      return;
    }
    if (context.mounted) {
      showTdMessage(context, 'Support email copied.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const PhosphorIcon(
        PhosphorIconsRegular.envelopeSimple,
        color: TdColors.emerald,
      ),
      title: const TdText(kSupportEmail),
      subtitle: const TdText('Tap to copy the support email'),
      trailing: const PhosphorIcon(
        PhosphorIconsRegular.copy,
        color: TdColors.textSecondary,
      ),
      onTap: () => unawaited(_copy(context)),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: TdSpace.sm),
      child: TdText(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: TdColors.textSecondary,
        ),
      ),
    );
  }
}
