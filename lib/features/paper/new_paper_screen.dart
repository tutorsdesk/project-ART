// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/localization.dart';
import '../../data/local_records.dart';
import '../../data/paper_document_store.dart';
import '../../paper/paper_document.dart';
import '../../paper/ssc_2027_pattern.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';
import '../paper_editor/paper_editor_screen.dart';

/// Time limits offered in minutes. ICT runs 30–40 minutes, the others 3 hours.
const List<int> kTimeLimitChoices = <int>[30, 40, 60, 90, 120, 180];

/// Largest total question count the OMR sheet can carry.
const int kMaxTotalQuestions = 100;

/// New Paper: pick a subject (prefills the SSC 2027 counts), adjust the
/// counts, add chapters or All chapters, and save a draft.
class NewPaperScreen extends StatefulWidget {
  const NewPaperScreen({
    required this.papers,
    this.documents = const PrefsPaperDocumentStore(),
    super.key,
  });

  final PaperStore papers;
  final PaperDocumentStore documents;

  @override
  State<NewPaperScreen> createState() => _NewPaperScreenState();
}

class _NewPaperScreenState extends State<NewPaperScreen> {
  late String _subject;
  late int _mcq;
  late int _cq;
  late int _short;
  late int _duration;
  bool _includeOmr = false;
  bool _allChapters = false;
  bool _saving = false;
  final List<String> _chapters = <String>[];
  final TextEditingController _title = TextEditingController();
  final TextEditingController _chapterInput = TextEditingController();

  @override
  void initState() {
    super.initState();
    final SscSubjectPattern first = kSscSubjectPatterns.first;
    _subject = first.name;
    _applyPattern(first);
  }

  @override
  void dispose() {
    _title.dispose();
    _chapterInput.dispose();
    super.dispose();
  }

  SscSubjectPattern get _pattern =>
      sscPatternFor(_subject) ?? kSscSubjectPatterns.first;

  int get _total => _mcq + _cq + _short;

  bool get _hasChapterSource => _chapters.isNotEmpty || _allChapters;

  bool get _canCreate =>
      !_saving &&
      _title.text.trim().isNotEmpty &&
      _hasChapterSource &&
      _total > 0 &&
      _total <= kMaxTotalQuestions;

  void _applyPattern(SscSubjectPattern p) {
    _subject = p.name;
    _mcq = p.mcqCount;
    _cq = p.cqCount;
    _short = p.shortCount;
    _duration =
        kTimeLimitChoices.contains(p.durationMinutes) ? p.durationMinutes : 180;
  }

  void _selectSubject(String name) {
    final SscSubjectPattern? p = sscPatternFor(name);
    if (p == null) {
      return;
    }
    setState(() => _applyPattern(p));
  }

  void _applyPreset(String preset) {
    final SscSubjectPattern p = _pattern;
    setState(() {
      switch (preset) {
        case 'pattern':
          _mcq = p.mcqCount;
          _cq = p.cqCount;
          _short = p.shortCount;
        case 'half':
          _mcq = (p.mcqCount + 1) ~/ 2;
          _cq = (p.cqCount + 1) ~/ 2;
          _short = (p.shortCount + 1) ~/ 2;
        case 'quick':
          _mcq = 10;
          _cq = 0;
          _short = 0;
      }
    });
  }

  void _addChapter() {
    final String name = _chapterInput.text.trim();
    if (name.isEmpty || _chapters.contains(name)) {
      return;
    }
    setState(() {
      _chapters.add(name);
      _chapterInput.clear();
    });
  }

  Future<void> _create() async {
    setState(() => _saving = true);
    try {
      final String id = DateTime.now().microsecondsSinceEpoch.toString();
      final PaperSummary paper = PaperSummary(
        id: id,
        title: _title.text.trim(),
        status: PaperStatus.draft,
        questionCount: _total,
        subject: _subject,
        mcqCount: _mcq,
        cqCount: _cq,
        shortCount: _short,
        durationMinutes: _duration,
        chapters: List<String>.of(_chapters),
        allChapters: _allChapters,
        includeOmr: _includeOmr,
      );
      await widget.papers.savePaper(paper);
      final PaperDocument doc = paperFromCounts(
        id: id,
        title: paper.title,
        subject: _subject,
        year: DateTime.now().year.toString(),
        timeLimitMinutes: _duration,
        mcq: _mcq,
        cq: _cq,
        short: _short,
        includeOmr: _includeOmr,
      );
      await widget.documents.saveDocument(doc);
      if (!mounted) {
        return;
      }
      // Replacing keeps the result: the shell refreshes its Papers list.
      unawaited(
        Navigator.of(context).pushReplacement<void, bool>(
          MaterialPageRoute<void>(
            builder: (BuildContext _) => PaperEditorScreen(
              summary: paper,
              papers: widget.papers,
              documents: widget.documents,
            ),
          ),
          result: true,
        ),
      );
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not save the paper. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final SscSubjectPattern p = _pattern;
    return Scaffold(
      appBar: AppBar(title: const TdText('New Paper')),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: ListView(
          padding: const EdgeInsets.all(TdSpace.md),
          children: <Widget>[
            const _SectionTitle('Subject'),
            Wrap(
              spacing: TdSpace.sm,
              runSpacing: TdSpace.sm,
              children: <Widget>[
                for (final SscSubjectPattern s in kSscSubjectPatterns)
                  ChoiceChip(
                    label: TdText(s.name),
                    selected: _subject == s.name,
                    selectedColor: TdColors.mint,
                    backgroundColor: TdColors.surface,
                    side: const BorderSide(color: TdColors.hairline),
                    onSelected: (bool _) => _selectSubject(s.name),
                  ),
              ],
            ),
            const SizedBox(height: TdSpace.xs),
            TdText(
              'Theory ${p.theoryMarks} · Practical ${p.practicalMarks} · '
              '${_timeLabel(p.durationMinutes)}',
              style: const TextStyle(color: TdColors.textSecondary),
            ),
            const SizedBox(height: TdSpace.lg),
            const _SectionTitle('Quick Presets'),
            Wrap(
              spacing: TdSpace.sm,
              runSpacing: TdSpace.sm,
              children: <Widget>[
                ActionChip(
                  label: const TdText('SSC pattern'),
                  onPressed: () => _applyPreset('pattern'),
                ),
                ActionChip(
                  label: const TdText('Half pattern'),
                  onPressed: () => _applyPreset('half'),
                ),
                ActionChip(
                  label: const TdText('Quick 10 MCQ'),
                  onPressed: () => _applyPreset('quick'),
                ),
              ],
            ),
            const SizedBox(height: TdSpace.lg),
            const _SectionTitle('Questions'),
            TdCard(
              child: Column(
                children: <Widget>[
                  _Stepper(
                    label: 'MCQ',
                    value: _mcq,
                    onChanged: (int v) => setState(() => _mcq = v),
                  ),
                  const Divider(height: 1, color: TdColors.hairline),
                  _Stepper(
                    label: 'CQ',
                    value: _cq,
                    onChanged: (int v) => setState(() => _cq = v),
                  ),
                  const Divider(height: 1, color: TdColors.hairline),
                  _Stepper(
                    label: 'Short',
                    value: _short,
                    onChanged: (int v) => setState(() => _short = v),
                  ),
                ],
              ),
            ),
            if (_total > kMaxTotalQuestions)
              const Padding(
                padding: EdgeInsets.only(top: TdSpace.xs),
                child: TdText(
                  'An OMR sheet holds at most 100 questions.',
                  style: TextStyle(color: TdColors.destructive),
                ),
              ),
            const SizedBox(height: TdSpace.lg),
            TextField(
              controller: _title,
              onChanged: (String _) => setState(() {}),
              decoration: InputDecoration(
                labelText: context.tr('Title'),
                hintText: context.tr('e.g. Physics Term Test 1'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: TdSpace.md),
            DropdownButtonFormField<int>(
              key: ValueKey<int>(_duration),
              initialValue: _duration,
              decoration: InputDecoration(
                labelText: context.tr('Time Limit'),
                border: const OutlineInputBorder(),
              ),
              items: <DropdownMenuItem<int>>[
                for (final int m in kTimeLimitChoices)
                  DropdownMenuItem<int>(value: m, child: TdText(_timeLabel(m))),
              ],
              onChanged: (int? v) {
                if (v != null) {
                  setState(() => _duration = v);
                }
              },
            ),
            const SizedBox(height: TdSpace.lg),
            const _SectionTitle('Chapters'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const TdText('All chapters'),
              value: _allChapters,
              onChanged: (bool v) => setState(() => _allChapters = v),
            ),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _chapterInput,
                    enabled: !_allChapters,
                    onSubmitted: (String _) => _addChapter(),
                    decoration: InputDecoration(
                      labelText: context.tr('Chapter'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Add chapter'),
                  onPressed: _allChapters ? null : _addChapter,
                  icon: const PhosphorIcon(PhosphorIconsRegular.plus),
                ),
              ],
            ),
            const SizedBox(height: TdSpace.xs),
            Wrap(
              spacing: TdSpace.sm,
              runSpacing: TdSpace.sm,
              children: <Widget>[
                for (final String c in _chapters)
                  InputChip(
                    label: TdText(c),
                    onDeleted: () => setState(() => _chapters.remove(c)),
                  ),
              ],
            ),
            const SizedBox(height: TdSpace.lg),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const TdText('Include OMR Answer Sheet'),
              value: _includeOmr,
              onChanged: (bool v) => setState(() => _includeOmr = v),
            ),
            const SizedBox(height: TdSpace.md),
            if (!_hasChapterSource)
              const Padding(
                padding: EdgeInsets.only(bottom: TdSpace.sm),
                child: TdText(
                  'Add a chapter or turn on All chapters to create the paper.',
                  style: TextStyle(color: TdColors.textSecondary),
                ),
              ),
            TdPrimaryButton(
              label: 'Create Paper →',
              onPressed: _canCreate ? () => _create() : null,
            ),
          ],
        ),
      ),
    );
  }

  static String _timeLabel(int minutes) {
    if (minutes % 60 == 0) {
      return '${minutes ~/ 60} h';
    }
    return '$minutes min';
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: TdSpace.sm),
      child: TdText(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: TdColors.textPrimary,
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(child: TdText(label)),
        IconButton(
          tooltip: 'Fewer $label',
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const PhosphorIcon(PhosphorIconsRegular.minus),
        ),
        SizedBox(
          width: 40,
          child: TdText(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          tooltip: 'More $label',
          onPressed:
              value < kMaxTotalQuestions ? () => onChanged(value + 1) : null,
          icon: const PhosphorIcon(PhosphorIconsRegular.plus),
        ),
      ],
    );
  }
}
