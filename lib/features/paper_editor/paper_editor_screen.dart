import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:printing/printing.dart';

import '../../core/localization.dart';
import '../../data/local_records.dart';
import '../../data/paper_document_store.dart';
import '../../omr/omr_scanner.dart';
import '../../omr/omr_sheet_pdf.dart';
import '../../paper/paper_document.dart';
import '../../paper/paper_editing.dart';
import '../../paper/paper_history.dart';
import '../../paper/paper_pdf.dart';
import '../../paper/ssc_2027_pattern.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import 'editor_sheets.dart';
import 'paper_preview.dart';

enum _SaveState { idle, saving, saved, failed }

/// Paper Editor: top bar, A4 preview, and the Quick Edit bar. Every committed
/// change is an undo step and is autosaved right away.
class PaperEditorScreen extends StatefulWidget {
  const PaperEditorScreen({
    required this.summary,
    required this.papers,
    required this.documents,
    super.key,
  });

  final PaperSummary summary;
  final PaperStore papers;
  final PaperDocumentStore documents;

  @override
  State<PaperEditorScreen> createState() => _PaperEditorScreenState();
}

class _PaperEditorScreenState extends State<PaperEditorScreen> {
  EditHistory<PaperDocument>? _history;
  bool _loadFailed = false;
  _SaveState _saveState = _SaveState.idle;
  Future<void> _saveQueue = Future<void>.value();
  final TextEditingController _titleController = TextEditingController();
  final FocusNode _titleFocus = FocusNode();

  PaperDocument get _doc => _history!.present;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.summary.title;
    _titleFocus.addListener(_onTitleFocusChanged);
    unawaited(_load());
  }

  @override
  void dispose() {
    _titleFocus.removeListener(_onTitleFocusChanged);
    _titleController.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _onTitleFocusChanged() {
    if (!_titleFocus.hasFocus) {
      _commitTitle();
    }
  }

  Future<void> _load() async {
    try {
      final PaperDocument? stored =
          await widget.documents.loadDocument(widget.summary.id);
      if (!mounted) {
        return;
      }
      final PaperDocument doc = stored ?? _documentFromSummary();
      setState(() {
        _history = EditHistory<PaperDocument>(doc);
        _titleController.text = doc.title;
      });
    } on Object {
      if (mounted) {
        setState(() => _loadFailed = true);
      }
    }
  }

  /// Papers saved before documents existed have only counts. Rebuild blank
  /// questions from those counts so the editor can open them.
  PaperDocument _documentFromSummary() {
    final PaperSummary s = widget.summary;
    return paperFromCounts(
      id: s.id,
      title: s.title,
      subject: s.subject.isEmpty ? kSscSubjectPatterns.first.name : s.subject,
      year: DateTime.now().year.toString(),
      timeLimitMinutes: s.durationMinutes,
      mcq: s.mcqCount,
      cq: s.cqCount,
      short: s.shortCount,
      includeOmr: s.includeOmr,
    );
  }

  static bool _sameDocument(PaperDocument a, PaperDocument b) {
    return jsonEncode(a.toMap()) == jsonEncode(b.toMap());
  }

  /// Records [next] as one undo step and autosaves it.
  void _commit(PaperDocument next) {
    final EditHistory<PaperDocument>? h = _history;
    if (h == null || _sameDocument(h.present, next)) {
      return;
    }
    h.push(next);
    _scheduleSave();
  }

  void _undo() {
    final EditHistory<PaperDocument>? h = _history;
    if (h == null || !h.canUndo) {
      return;
    }
    h.undo();
    _afterHistoryMove();
  }

  void _redo() {
    final EditHistory<PaperDocument>? h = _history;
    if (h == null || !h.canRedo) {
      return;
    }
    h.redo();
    _afterHistoryMove();
  }

  void _afterHistoryMove() {
    _titleController.text = _doc.title;
    _scheduleSave();
  }

  void _scheduleSave() {
    setState(() => _saveState = _SaveState.saving);
    _saveQueue = _saveQueue.then((_) => _writeCurrent());
    unawaited(_saveQueue);
  }

  /// Writes the present document and its index row. Queued so that an older
  /// write can never finish after a newer one.
  Future<void> _writeCurrent() async {
    final EditHistory<PaperDocument>? h = _history;
    if (h == null) {
      return;
    }
    final PaperDocument doc = h.present;
    try {
      await widget.documents.saveDocument(doc);
      await widget.papers.updatePaper(
        summaryOf(
          doc,
          status: widget.summary.status,
          chapters: widget.summary.chapters,
          allChapters: widget.summary.allChapters,
        ),
      );
      _setSaveState(_SaveState.saved);
    } on Object {
      _setSaveState(_SaveState.failed);
    }
  }

  void _setSaveState(_SaveState state) {
    if (mounted) {
      setState(() => _saveState = state);
    }
  }

  void _commitTitle() {
    if (_history == null) {
      return;
    }
    final String next = _titleController.text.trim();
    if (next.isEmpty) {
      _titleController.text = _doc.title;
      showTdMessage(context, 'The title cannot be empty.');
      return;
    }
    _commit(_doc.copyWith(title: next));
  }

  Future<void> _addQuestion() async {
    final QuestionKind? kind = await showAddKindSheet(context);
    if (kind == null || !mounted) {
      return;
    }
    final PaperDocument next = addQuestion(_doc, kind);
    _commit(next);
    await _editQuestion(next.questions.last.id);
  }

  Future<void> _editQuestion(String id) async {
    final int index =
        _doc.questions.indexWhere((PaperQuestion q) => q.id == id);
    if (index < 0) {
      return;
    }
    await showQuestionSheet(
      context,
      question: _doc.questions[index],
      number: index + 1,
      onSave: (PaperQuestion next) => _commit(updateQuestion(_doc, next)),
      onDelete: () => _commit(removeQuestion(_doc, id)),
    );
  }

  Future<void> _reorder() async {
    final List<PaperQuestion>? order =
        await showReorderSheet(context, _doc.questions);
    if (order == null || !mounted) {
      return;
    }
    _commit(_doc.copyWith(questions: order));
  }

  Future<void> _textSettings() async {
    final ({int fontSize, bool optionsInRow})? picked =
        await showTextSettingsSheet(
      context,
      fontSize: _doc.fontSize,
      optionsInRow: _doc.optionsInRow,
    );
    if (picked == null || !mounted) {
      return;
    }
    _commit(
      _doc.copyWith(
        fontSize: clampFontSize(picked.fontSize),
        optionsInRow: picked.optionsInRow,
      ),
    );
  }

  Future<void> _printPdf() async {
    final PaperDocument doc = _doc;
    try {
      final Uint8List bytes = await buildPaperPdf(
        doc,
        language: appLanguage.value,
      );
      if (!mounted) {
        return;
      }
      await Printing.layoutPdf(
        name: doc.title,
        onLayout: (PdfPageFormat _) async => bytes,
      );
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not build the PDF. Try again.');
      }
    }
  }

  Future<void> _printOmr() async {
    final int mcq = _doc.mcqCount;
    if (mcq == 0) {
      showTdMessage(context, 'Add MCQs before printing an OMR sheet.');
      return;
    }
    if (mcq > kMaxOmrMcq) {
      showTdMessage(context, 'An OMR sheet holds up to $kMaxOmrMcq MCQs.');
      return;
    }
    final int sheet = kSupportedQuestionCounts.firstWhere((int c) => c >= mcq);
    if (sheet != mcq) {
      showTdMessage(
        context,
        'Printing a $sheet-question OMR sheet for $mcq MCQs.',
      );
    }
    try {
      final Uint8List bytes =
          await generateBlankOmrSheetPdf(questionCount: sheet);
      if (!mounted) {
        return;
      }
      await Printing.layoutPdf(
        name: 'blank_omr_${sheet}q',
        onLayout: (PdfPageFormat _) async => bytes,
      );
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not build the OMR sheet. Try again.');
      }
    }
  }

  Future<void> _duplicate() async {
    final PaperDocument source = _doc;
    final PaperDocument copy = duplicateDocument(
      source,
      id: newPaperId(),
      title: '${source.title} (copy)',
    );
    try {
      await widget.documents.saveDocument(copy);
      await widget.papers.savePaper(
        summaryOf(
          copy,
          status: widget.summary.status,
          chapters: widget.summary.chapters,
          allChapters: widget.summary.allChapters,
        ),
      );
      if (mounted) {
        showTdMessage(context, 'Copy saved to Papers.');
      }
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not duplicate. Try again.');
      }
    }
  }

  Future<void> _confirmDelete() async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const TdText('Delete this paper?'),
          content: const TdText(
            'The paper and its questions will be removed from this device.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const TdText('Cancel'),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: TdColors.destructive,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const TdText('Delete'),
            ),
          ],
        );
      },
    );
    if (ok != true || !mounted) {
      return;
    }
    try {
      await _saveQueue;
      await widget.documents.deleteDocument(widget.summary.id);
      await widget.papers.deletePaper(widget.summary.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not delete. Try again.');
      }
    }
  }

  void _onMenu(String value) {
    if (value == 'duplicate') {
      unawaited(_duplicate());
    } else if (value == 'delete') {
      unawaited(_confirmDelete());
    }
  }

  @override
  Widget build(BuildContext context) {
    final EditHistory<PaperDocument>? h = _history;
    return Scaffold(
      backgroundColor: TdColors.scaffold,
      body: SafeArea(
        child: _loadFailed
            ? const TdEmptyState(message: 'Could not open this paper.')
            : h == null
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: <Widget>[
                      _topBar(h),
                      Expanded(child: _preview()),
                      _quickBar(),
                    ],
                  ),
      ),
    );
  }

  Widget _topBar(EditHistory<PaperDocument> h) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TdSpace.xs,
        TdSpace.xs,
        TdSpace.xs,
        TdSpace.xs,
      ),
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: context.tr('Back'),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const PhosphorIcon(
              PhosphorIconsRegular.caretLeft,
              color: TdColors.textPrimary,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  key: const ValueKey<String>('editor-title'),
                  controller: _titleController,
                  focusNode: _titleFocus,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _commitTitle(),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: context.tr('Paper title'),
                  ),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: TdColors.textPrimary,
                  ),
                ),
                TdText(
                  _saveLabel(),
                  style: const TextStyle(
                    fontSize: 12,
                    color: TdColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: context.tr('Undo'),
            onPressed: h.canUndo ? _undo : null,
            icon: const PhosphorIcon(
              PhosphorIconsRegular.arrowCounterClockwise,
            ),
          ),
          IconButton(
            tooltip: context.tr('Redo'),
            onPressed: h.canRedo ? _redo : null,
            icon: const PhosphorIcon(PhosphorIconsRegular.arrowClockwise),
          ),
          PopupMenuButton<String>(
            tooltip: context.tr('More'),
            onSelected: _onMenu,
            itemBuilder: (BuildContext _) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'duplicate',
                child: TdText('Duplicate'),
              ),
              PopupMenuItem<String>(
                value: 'delete',
                child: TdText(
                  'Delete',
                  style: TextStyle(color: TdColors.destructive),
                ),
              ),
            ],
            icon: const PhosphorIcon(PhosphorIconsRegular.dotsThree),
          ),
        ],
      ),
    );
  }

  String _saveLabel() {
    switch (_saveState) {
      case _SaveState.idle:
        return '';
      case _SaveState.saving:
        return 'Saving…';
      case _SaveState.saved:
        return 'Saved';
      case _SaveState.failed:
        return 'Not saved. Changes are kept; try another edit.';
    }
  }

  Widget _preview() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double width = box.maxWidth < 760 ? box.maxWidth - 32 : 720;
        return InteractiveViewer(
          constrained: false,
          minScale: 1,
          maxScale: 3,
          boundaryMargin: const EdgeInsets.all(TdSpace.md),
          child: Padding(
            padding: const EdgeInsets.all(TdSpace.md),
            child: SizedBox(
              width: width,
              child: PaperPreviewCard(
                doc: _doc,
                onTapQuestion: (String id) => unawaited(_editQuestion(id)),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _quickBar() {
    return Container(
      decoration: const BoxDecoration(
        color: TdColors.surface,
        border: Border(top: BorderSide(color: TdColors.hairline)),
      ),
      child: Row(
        children: <Widget>[
          _quick('Add Q', PhosphorIconsRegular.plus, _addQuestion),
          _quick('Reorder', PhosphorIconsRegular.arrowsDownUp, _reorder),
          _quick('Text', PhosphorIconsRegular.textAa, _textSettings),
          _quick('Print PDF', PhosphorIconsRegular.printer, _printPdf),
          _quick('Print OMR', PhosphorIconsRegular.checkSquare, _printOmr),
        ],
      ),
    );
  }

  Widget _quick(String label, IconData icon, Future<void> Function() onTap) {
    return Expanded(
      child: InkWell(
        onTap: () => unawaited(onTap()),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: TdSpace.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              PhosphorIcon(icon, color: TdColors.emerald),
              const SizedBox(height: TdSpace.xs),
              TdText(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: TdColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
