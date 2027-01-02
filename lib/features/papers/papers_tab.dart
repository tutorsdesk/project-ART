// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/localization.dart';
import '../../data/local_records.dart';
import '../../data/paper_document_store.dart';
import '../../paper/paper_document.dart';
import '../../paper/paper_editing.dart';
import '../../paper/ssc_2027_pattern.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';
import '../paper_editor/add_paper_dialog.dart';
import '../paper_editor/paper_editor_screen.dart';

/// Filter chips shown under the search field.
enum PaperFilter {
  all('All'),
  drafts('Drafts'),
  ready('Ready'),
  archived('Archived');

  const PaperFilter(this.label);

  final String label;

  bool matches(PaperSummary paper) {
    switch (this) {
      case PaperFilter.all:
        return true;
      case PaperFilter.drafts:
        return paper.status == PaperStatus.draft;
      case PaperFilter.ready:
        return paper.status == PaperStatus.ready;
      case PaperFilter.archived:
        return paper.status == PaperStatus.archived;
    }
  }
}

/// Papers tab: search, filter chips, and paper cards.
class PapersTab extends StatefulWidget {
  const PapersTab({
    required this.papers,
    required this.refreshToken,
    required this.onNewPaper,
    this.onScanOmr,
    this.documents = const PrefsPaperDocumentStore(),
    super.key,
  });

  final PaperStore papers;
  final PaperDocumentStore documents;

  /// Bumped by the shell on every visit to this tab.
  final int refreshToken;
  final VoidCallback onNewPaper;
  final VoidCallback? onScanOmr;

  @override
  State<PapersTab> createState() => _PapersTabState();
}

class _PapersTabState extends State<PapersTab> {
  List<PaperSummary> _papers = const <PaperSummary>[];
  PaperFilter _filter = PaperFilter.all;
  String _query = '';
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant PapersTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final List<PaperSummary> rows = await widget.papers.loadPapers();
      if (!mounted) {
        return;
      }
      setState(() {
        _papers = rows;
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

  /// Add a Paper: title, subject, and year, then a photo or PDF source.
  Future<void> _addPaper() async {
    final AddPaperRequest? request = await showAddPaperDialog(context);
    if (request == null || !mounted) {
      return;
    }
    String message;
    if (request.source == AddPaperSource.photos) {
      final List<XFile> files;
      try {
        files = await ImagePicker().pickMultiImage();
      } on Object {
        if (mounted) {
          showTdMessage(
            context,
            'Photos are not available here. Try New Paper.',
          );
        }
        return;
      }
      if (files.isEmpty || !mounted) {
        return;
      }
      message =
          'Received ${files.length} photo(s). Reading questions from photos '
          'is not built yet, so add questions in the editor.';
    } else {
      message = 'PDF import is not built yet. Add questions in the editor.';
    }
    final PaperDocument doc = paperFromCounts(
      id: newPaperId(),
      title: request.title,
      subject: request.subject,
      year: request.year,
      timeLimitMinutes: sscPatternFor(request.subject)?.durationMinutes ?? 180,
      mcq: 0,
      cq: 0,
      short: 0,
    );
    final PaperSummary summary = summaryOf(doc, status: PaperStatus.draft);
    try {
      await widget.documents.saveDocument(doc);
      await widget.papers.savePaper(summary);
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not create the paper. Try again.');
      }
      return;
    }
    if (!mounted) {
      return;
    }
    unawaited(_openEditor(summary));
    showTdMessage(context, message);
  }

  /// Opens the editor, then refreshes the list since the paper may have
  /// changed or been deleted.
  Future<void> _openEditor(PaperSummary paper) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => PaperEditorScreen(
          summary: paper,
          papers: widget.papers,
          documents: widget.documents,
        ),
      ),
    );
    if (mounted) {
      unawaited(_load());
    }
  }

  List<PaperSummary> get _visible {
    final String q = _query.trim().toLowerCase();
    return _papers
        .where((PaperSummary p) => _filter.matches(p))
        .where(
          (PaperSummary p) => q.isEmpty || p.title.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(TdSpace.md),
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Expanded(
                    child: TdText(
                      'Papers',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: TdColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onNewPaper,
                    child: const TdText('New Paper'),
                  ),
                  IconButton(
                    tooltip: context.tr('Add a paper'),
                    onPressed: () => unawaited(_addPaper()),
                    icon: const PhosphorIcon(
                      PhosphorIconsRegular.plus,
                      color: TdColors.emerald,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: TdSpace.sm),
              TextField(
                onChanged: (String v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: context.tr('Search papers'),
                  filled: true,
                  fillColor: TdColors.surface,
                  prefixIcon: const PhosphorIcon(
                    PhosphorIconsRegular.magnifyingGlass,
                    color: TdColors.textSecondary,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(TdRadius.control),
                    borderSide: const BorderSide(color: TdColors.hairline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(TdRadius.control),
                    borderSide: const BorderSide(color: TdColors.hairline),
                  ),
                ),
              ),
              const SizedBox(height: TdSpace.sm),
              Wrap(
                spacing: TdSpace.sm,
                children: <Widget>[
                  for (final PaperFilter f in PaperFilter.values)
                    ChoiceChip(
                      label: TdText(f.label),
                      selected: _filter == f,
                      selectedColor: TdColors.mint,
                      backgroundColor: TdColors.surface,
                      side: const BorderSide(color: TdColors.hairline),
                      onSelected: (bool _) => setState(() => _filter = f),
                    ),
                ],
              ),
              const SizedBox(height: TdSpace.md),
              _buildBody(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(TdSpace.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_failed) {
      return TdCard(
        child: Column(
          children: <Widget>[
            const TdText(
              'Could not load papers.',
              style: TextStyle(color: TdColors.textSecondary),
            ),
            TextButton(
              onPressed: () => _load(),
              child: const TdText('Try again'),
            ),
          ],
        ),
      );
    }
    final List<PaperSummary> visible = _visible;
    if (visible.isEmpty) {
      return TdCard(
        child: TdEmptyState(
          message: _papers.isEmpty
              ? 'No papers yet. Use + to create your first paper.'
              : 'No papers match this search or filter.',
        ),
      );
    }
    return Column(
      children: <Widget>[
        for (final PaperSummary paper in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: TdSpace.sm),
            child: _PaperCard(
              paper: paper,
              onScanOmr: widget.onScanOmr,
              onEdit: (PaperSummary p) => unawaited(_openEditor(p)),
            ),
          ),
      ],
    );
  }
}

class _PaperCard extends StatelessWidget {
  const _PaperCard({required this.paper, this.onScanOmr, this.onEdit});

  final VoidCallback? onScanOmr;
  final void Function(PaperSummary paper)? onEdit;

  final PaperSummary paper;

  @override
  Widget build(BuildContext context) {
    return TdCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TdText(
            paper.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: TdColors.textPrimary,
            ),
          ),
          const SizedBox(height: TdSpace.xs),
          TdText(
            '${paper.questionCount} questions · ${_statusLabel(paper.status)}',
            style: const TextStyle(color: TdColors.textSecondary),
          ),
          Row(
            children: <Widget>[
              TextButton(
                onPressed: () => onEdit?.call(paper),
                child: const TdText('Edit'),
              ),
              _action(context, 'PDF'),
              TextButton(
                onPressed: onScanOmr,
                child: const TdText('Scan OMR'),
              ),
              const Spacer(),
              IconButton(
                tooltip: context.tr('More'),
                onPressed: () =>
                    showTdMessage(context, 'Coming in the next build'),
                icon: const PhosphorIcon(
                  PhosphorIconsRegular.dotsThreeVertical,
                  color: TdColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _action(BuildContext context, String label) {
    return TextButton(
      onPressed: () => showTdMessage(context, 'Coming in the next build'),
      child: TdText(label),
    );
  }

  static String _statusLabel(PaperStatus status) {
    switch (status) {
      case PaperStatus.draft:
        return 'Draft';
      case PaperStatus.ready:
        return 'Ready';
      case PaperStatus.archived:
        return 'Archived';
    }
  }
}
