import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/localization.dart';
import '../../paper/paper_document.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';

/// Bottom sheets used by the Paper Editor. Each sheet reports back through
/// its callbacks or its pop value; the editor commits the change.

/// Asks which kind of question to add.
Future<QuestionKind?> showAddKindSheet(BuildContext context) {
  return showModalBottomSheet<QuestionKind>(
    context: context,
    backgroundColor: TdColors.surface,
    builder: (BuildContext sheetContext) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const ListTile(
              title: TdText(
                'Add a question',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            for (final QuestionKind kind in QuestionKind.values)
              ListTile(
                key: ValueKey<String>('add-${kind.name}'),
                title: TdText(kind.label),
                subtitle: TdText(sheetContext.tr(sectionTitleOf(kind))),
                onTap: () => Navigator.of(sheetContext).pop(kind),
              ),
          ],
        ),
      );
    },
  );
}

/// Edits one question. [onSave] and [onDelete] run before the sheet closes.
Future<void> showQuestionSheet(
  BuildContext context, {
  required PaperQuestion question,
  required int number,
  required void Function(PaperQuestion next) onSave,
  required void Function() onDelete,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TdColors.surface,
    builder: (BuildContext sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: _QuestionEditor(
          question: question,
          number: number,
          onSave: (PaperQuestion next) {
            onSave(next);
            Navigator.of(sheetContext).pop();
          },
          onDelete: () {
            onDelete();
            Navigator.of(sheetContext).pop();
          },
        ),
      );
    },
  );
}

class _QuestionEditor extends StatefulWidget {
  const _QuestionEditor({
    required this.question,
    required this.number,
    required this.onSave,
    required this.onDelete,
  });

  final PaperQuestion question;
  final int number;
  final void Function(PaperQuestion next) onSave;
  final VoidCallback onDelete;

  @override
  State<_QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<_QuestionEditor> {
  late final TextEditingController _text;
  late final List<TextEditingController> _options;
  late int _marks;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.question.text);
    _options = <TextEditingController>[
      for (final String o in widget.question.options)
        TextEditingController(text: o),
    ];
    _marks = widget.question.marks;
  }

  @override
  void dispose() {
    _text.dispose();
    for (final TextEditingController c in _options) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isMcq => widget.question.kind == QuestionKind.mcq;

  void _save() {
    widget.onSave(
      widget.question.copyWith(
        text: _text.text.trim(),
        marks: _marks,
        options: <String>[
          for (final TextEditingController c in _options) c.text.trim(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(TdSpace.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TdText(
            'Q${widget.number} · ${widget.question.kind.label}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: TdColors.textPrimary,
            ),
          ),
          const SizedBox(height: TdSpace.sm),
          TextField(
            key: const ValueKey<String>('question-text'),
            controller: _text,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: context.tr('Question text'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: TdSpace.md),
          Row(
            children: <Widget>[
              const TdText(
                'Marks',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              IconButton(
                tooltip: context.tr('Fewer marks'),
                onPressed:
                    _marks > 0 ? () => setState(() => _marks -= 1) : null,
                icon: const PhosphorIcon(PhosphorIconsRegular.minus),
              ),
              TdText('$_marks', style: const TextStyle(fontSize: 16)),
              IconButton(
                tooltip: context.tr('More marks'),
                onPressed: _marks < kMaxMarks
                    ? () => setState(() => _marks += 1)
                    : null,
                icon: const PhosphorIcon(PhosphorIconsRegular.plus),
              ),
            ],
          ),
          if (_isMcq) ..._optionFields(),
          const SizedBox(height: TdSpace.md),
          TdPrimaryButton(label: 'Save', onPressed: _save),
          TextButton(
            onPressed: widget.onDelete,
            style: TextButton.styleFrom(foregroundColor: TdColors.destructive),
            child: const TdText('Delete question'),
          ),
        ],
      ),
    );
  }

  List<Widget> _optionFields() {
    return <Widget>[
      const SizedBox(height: TdSpace.sm),
      for (int i = 0; i < _options.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: TdSpace.sm),
          child: TextField(
            controller: _options[i],
            decoration: InputDecoration(
              labelText: 'Option ${optionLetter(i)}',
              border: const OutlineInputBorder(),
            ),
          ),
        ),
      Row(
        children: <Widget>[
          TextButton(
            onPressed: _options.length < kMaxOptions ? _addOption : null,
            child: const TdText('Add option'),
          ),
          TextButton(
            onPressed: _options.length > 2 ? _removeOption : null,
            child: const TdText('Remove option'),
          ),
        ],
      ),
    ];
  }

  void _addOption() {
    setState(() => _options.add(TextEditingController()));
  }

  void _removeOption() {
    setState(() => _options.removeLast().dispose());
  }
}

/// Reorder sheet. Returns the new question order, or null when dismissed.
Future<List<PaperQuestion>?> showReorderSheet(
  BuildContext context,
  List<PaperQuestion> questions,
) {
  return showModalBottomSheet<List<PaperQuestion>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TdColors.surface,
    builder: (BuildContext sheetContext) {
      return _ReorderSheet(questions: questions);
    },
  );
}

class _ReorderSheet extends StatefulWidget {
  const _ReorderSheet({required this.questions});

  final List<PaperQuestion> questions;

  @override
  State<_ReorderSheet> createState() => _ReorderSheetState();
}

class _ReorderSheetState extends State<_ReorderSheet> {
  late final List<PaperQuestion> _order;

  @override
  void initState() {
    super.initState();
    _order = List<PaperQuestion>.of(widget.questions);
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      int target = newIndex;
      if (target > oldIndex) {
        target -= 1;
      }
      final PaperQuestion moved = _order.removeAt(oldIndex);
      _order.insert(target, moved);
    });
  }

  @override
  Widget build(BuildContext context) {
    final double height = MediaQuery.sizeOf(context).height * 0.6;
    return SafeArea(
      child: SizedBox(
        height: height,
        child: Column(
          children: <Widget>[
            const ListTile(
              title: TdText(
                'Reorder questions',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              child: _order.isEmpty
                  ? const Center(child: TdText('No questions to reorder.'))
                  : ReorderableListView.builder(
                      buildDefaultDragHandles: false,
                      itemCount: _order.length,
                      onReorder: _onReorder,
                      itemBuilder: (BuildContext context, int i) {
                        final PaperQuestion q = _order[i];
                        final String preview =
                            q.isBlank ? '(empty question)' : q.text;
                        return ListTile(
                          key: ValueKey<String>('reorder-${q.id}'),
                          leading: ReorderableDragStartListener(
                            index: i,
                            child: const PhosphorIcon(
                              PhosphorIconsRegular.dotsSixVertical,
                            ),
                          ),
                          title: TdText(
                            'Q${i + 1} · ${q.kind.label} · $preview',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(TdSpace.md),
              child: TdPrimaryButton(
                label: 'Done',
                onPressed: () => Navigator.of(context).pop(_order),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Text settings: font size and option layout. Returns the chosen values,
/// or null when dismissed.
Future<({int fontSize, bool optionsInRow})?> showTextSettingsSheet(
  BuildContext context, {
  required int fontSize,
  required bool optionsInRow,
}) {
  return showModalBottomSheet<({int fontSize, bool optionsInRow})>(
    context: context,
    backgroundColor: TdColors.surface,
    builder: (BuildContext sheetContext) {
      return _TextSettingsSheet(
        fontSize: fontSize,
        optionsInRow: optionsInRow,
      );
    },
  );
}

class _TextSettingsSheet extends StatefulWidget {
  const _TextSettingsSheet({
    required this.fontSize,
    required this.optionsInRow,
  });

  final int fontSize;
  final bool optionsInRow;

  @override
  State<_TextSettingsSheet> createState() => _TextSettingsSheetState();
}

class _TextSettingsSheetState extends State<_TextSettingsSheet> {
  late int _size = widget.fontSize;
  late bool _inRow = widget.optionsInRow;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(TdSpace.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const TdText(
              'Text and layout',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            Row(
              children: <Widget>[
                const TdText('Font size'),
                const Spacer(),
                IconButton(
                  tooltip: context.tr('Smaller text'),
                  onPressed: _size > kMinFontSize
                      ? () => setState(() => _size -= 1)
                      : null,
                  icon: const PhosphorIcon(PhosphorIconsRegular.minus),
                ),
                TdText('$_size pt'),
                IconButton(
                  tooltip: context.tr('Larger text'),
                  onPressed: _size < kMaxFontSize
                      ? () => setState(() => _size += 1)
                      : null,
                  icon: const PhosphorIcon(PhosphorIconsRegular.plus),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const TdText('Options in one row'),
              value: _inRow,
              onChanged: (bool v) => setState(() => _inRow = v),
            ),
            const SizedBox(height: TdSpace.sm),
            TdPrimaryButton(
              label: 'Done',
              onPressed: () => Navigator.of(context).pop(
                (fontSize: _size, optionsInRow: _inRow),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
