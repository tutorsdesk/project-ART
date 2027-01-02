import 'package:flutter/material.dart';

import '../../core/localization.dart';
import '../../paper/paper_document.dart';
import '../../paper/paper_labels.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';

/// White A4-style preview of a paper. Tapping a question opens its editor.
/// Text stays dark on white regardless of the app's matte theme.
class PaperPreviewCard extends StatelessWidget {
  const PaperPreviewCard({
    required this.doc,
    required this.onTapQuestion,
    super.key,
  });

  final PaperDocument doc;
  final void Function(String questionId) onTapQuestion;

  static const Color _ink = Color(0xFF111111);
  static const Color _muted = Color(0xFF6B6B6B);

  @override
  Widget build(BuildContext context) {
    final double base = doc.fontSize.toDouble();
    final TextStyle body = TextStyle(fontSize: base, color: _ink, height: 1.4);
    final String lang = context.uiLanguage;
    final String yearLabel = context.tr('Year');
    final String timeLabel = context.tr('Time');
    final String timeText = localizedTimeLimit(doc.timeLimitMinutes, lang);
    final List<Widget> children = <Widget>[
      TdText(
        doc.title.isEmpty ? context.tr('Untitled paper') : doc.title,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: base + 6,
          fontWeight: FontWeight.w700,
          color: _ink,
        ),
      ),
      const SizedBox(height: TdSpace.xs),
      TdText(
        '${doc.subject} · $yearLabel ${doc.year}',
        textAlign: TextAlign.center,
        style: body,
      ),
      const SizedBox(height: TdSpace.xs),
      Row(
        children: <Widget>[
          Expanded(
            child: TdText(
              '$timeLabel: $timeText',
              style: body,
            ),
          ),
          TdText(
            '${context.tr('Full Marks')}: ${doc.totalMarks}',
            style: body,
          ),
        ],
      ),
      const Divider(color: _muted, height: TdSpace.lg),
    ];
    if (doc.questions.isEmpty) {
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: TdSpace.xl),
          child: TdText(
            context.tr('No questions yet. Tap Add Q to start.'),
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: base),
          ),
        ),
      );
    }
    QuestionKind? section;
    for (int i = 0; i < doc.questions.length; i++) {
      final PaperQuestion q = doc.questions[i];
      if (q.kind != section) {
        section = q.kind;
        children.add(const SizedBox(height: TdSpace.sm));
        children.add(
          TdText(
            context.tr(sectionTitleOf(q.kind)),
            style: TextStyle(
              fontSize: base + 2,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
        );
      }
      children.add(_questionRow(context, q, i, body));
    }
    return DefaultTextStyle(
      style: const TextStyle(fontFamily: TdFonts.paper),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 560),
        padding: const EdgeInsets.all(TdSpace.lg),
        decoration: BoxDecoration(
          color: TdColors.surface,
          borderRadius: BorderRadius.circular(TdRadius.control),
          border: Border.all(color: TdColors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  Widget _questionRow(
    BuildContext context,
    PaperQuestion q,
    int index,
    TextStyle body,
  ) {
    final bool blank = q.isBlank;
    final String text = blank ? context.tr('(empty question)') : q.text;
    return InkWell(
      key: ValueKey<String>('question-${q.id}'),
      onTap: () => onTapQuestion(q.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TdSpace.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: TdText(
                    '${index + 1}. $text',
                    style: blank ? body.copyWith(color: _muted) : body,
                  ),
                ),
                TdText('[${q.marks}]', style: body),
              ],
            ),
            if (q.kind == QuestionKind.mcq && q.options.isNotEmpty)
              _options(q, body),
          ],
        ),
      ),
    );
  }

  Widget _options(PaperQuestion q, TextStyle body) {
    final List<Widget> items = <Widget>[
      for (int o = 0; o < q.options.length; o++)
        TdText('${optionLetter(o)}. ${q.options[o]}', style: body),
    ];
    const EdgeInsets pad = EdgeInsets.only(left: TdSpace.md, top: 2);
    if (doc.optionsInRow) {
      return Padding(
        padding: pad,
        child: Wrap(spacing: TdSpace.lg, children: items),
      );
    }
    return Padding(
      padding: pad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items,
      ),
    );
  }
}
