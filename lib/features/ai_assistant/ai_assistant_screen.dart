import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/localization.dart';
import '../../services/ai_assistant_service.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';

/// Suggested SSC 2027 prompts. Tapping one fills and sends it when the
/// assistant is connected.
const List<String> kAiPromptChips = <String>[
  'Plan a 100-mark SSC 2027 Physics paper',
  'Explain the SSC 2027 ICT pattern',
  'Make MCQs on Bangla grammar',
  'How do I print pink drop-out OMR sheets?',
];

class _ChatLine {
  const _ChatLine(this.text, {required this.fromUser, this.isError = false});

  final String text;
  final bool fromUser;
  final bool isError;
}

/// Chat-style AI Assistant. With no connected service it shows a banner,
/// disables sending, and never makes up a reply.
class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({
    this.service = const UnconfiguredAiAssistantService(),
    super.key,
  });

  final AiAssistantService service;

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final TextEditingController _input = TextEditingController();
  final List<_ChatLine> _lines = <_ChatLine>[];
  bool _sending = false;

  bool get _connected => widget.service.isConfigured;

  bool get _canSend => _connected && !_sending && _input.text.trim().isNotEmpty;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final String text = (preset ?? _input.text).trim();
    if (text.isEmpty || _sending || !_connected) {
      return;
    }
    setState(() {
      _lines.add(_ChatLine(text, fromUser: true));
      _input.clear();
      _sending = true;
    });
    try {
      final AiReply reply = await widget.service.ask(text);
      if (!mounted) {
        return;
      }
      setState(() => _lines.add(_ChatLine(reply.text, fromUser: false)));
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      final String message = error is AiAssistantException
          ? error.message
          : 'Could not get a reply. Try again.';
      setState(
        () => _lines.add(
          _ChatLine(message, fromUser: false, isError: true),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const TdText('AI Assistant')),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            if (!_connected) const _NotConnectedBanner(),
            Expanded(
              child: _lines.isEmpty
                  ? const _EmptyHint()
                  : ListView(
                      padding: const EdgeInsets.all(TdSpace.md),
                      children: <Widget>[
                        for (final _ChatLine line in _lines)
                          _Bubble(line: line),
                      ],
                    ),
            ),
            _PromptChips(
              enabled: _connected && !_sending,
              onPick: (String prompt) => _send(prompt),
            ),
            _Composer(
              controller: _input,
              canSend: _canSend,
              onChanged: () => setState(() {}),
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _NotConnectedBanner extends StatelessWidget {
  const _NotConnectedBanner();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(TdSpace.md, TdSpace.md, TdSpace.md, 0),
      child: TdCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            PhosphorIcon(
              PhosphorIconsRegular.plugs,
              color: TdColors.textSecondary,
            ),
            SizedBox(width: TdSpace.sm),
            Expanded(
              child: TdText(
                'AI Assistant is not connected in this build. Messages are '
                'not sent anywhere, and no replies are made up.',
                style: TextStyle(color: TdColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(TdSpace.lg),
        child: TdText(
          'Ask about SSC 2027 papers, subject patterns, or OMR sheets.',
          textAlign: TextAlign.center,
          style: TextStyle(color: TdColors.textSecondary),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.line});

  final _ChatLine line;

  @override
  Widget build(BuildContext context) {
    Color fill = TdColors.surface;
    Color ink = TdColors.textPrimary;
    if (line.fromUser) {
      fill = TdColors.mint;
    } else if (line.isError) {
      fill = TdColors.gradeWrongFill;
      ink = TdColors.destructive;
    }
    return Align(
      alignment: line.fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: TdSpace.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: TdSpace.md,
          vertical: TdSpace.sm,
        ),
        constraints: const BoxConstraints(maxWidth: 520),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(TdRadius.control),
          border: Border.all(color: TdColors.hairline),
        ),
        child: TdText(line.text, style: TextStyle(color: ink)),
      ),
    );
  }
}

class _PromptChips extends StatelessWidget {
  const _PromptChips({required this.enabled, required this.onPick});

  final bool enabled;
  final void Function(String prompt) onPick;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: TdSpace.md),
        children: <Widget>[
          for (final String prompt in kAiPromptChips)
            Padding(
              padding: const EdgeInsets.only(right: TdSpace.sm),
              child: ActionChip(
                label: TdText(prompt),
                backgroundColor: TdColors.surface,
                side: const BorderSide(color: TdColors.hairline),
                onPressed: enabled ? () => onPick(prompt) : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.canSend,
    required this.onChanged,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool canSend;
  final VoidCallback onChanged;
  final Future<void> Function([String? preset]) onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        TdSpace.md,
        TdSpace.sm,
        TdSpace.sm,
        TdSpace.sm,
      ),
      decoration: const BoxDecoration(
        color: TdColors.surface,
        border: Border(top: BorderSide(color: TdColors.hairline)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              onChanged: (String _) => onChanged(),
              decoration: InputDecoration(
                hintText: context.tr('Ask about an SSC 2027 paper'),
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            tooltip: context.tr('Send'),
            onPressed: canSend ? () => onSend() : null,
            icon: const PhosphorIcon(PhosphorIconsRegular.paperPlaneRight),
          ),
        ],
      ),
    );
  }
}
