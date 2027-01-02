import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/localization.dart';
import '../../paper/paper_document.dart';
import '../../paper/ssc_2027_pattern.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';

/// Where a new paper's content should come from.
enum AddPaperSource { photos, pdf }

/// Result of the Add a Paper dialog once the form is valid.
final class AddPaperRequest {
  const AddPaperRequest({
    required this.title,
    required this.subject,
    required this.year,
    required this.source,
  });

  final String title;
  final String subject;
  final String year;
  final AddPaperSource source;
}

/// Flat modal for starting a paper from photos or a PDF. Returns null when
/// cancelled. The title and year must be valid before a source is chosen.
Future<AddPaperRequest?> showAddPaperDialog(BuildContext context) {
  return showDialog<AddPaperRequest>(
    context: context,
    builder: (BuildContext _) => const _AddPaperDialog(),
  );
}

class _AddPaperDialog extends StatefulWidget {
  const _AddPaperDialog();

  @override
  State<_AddPaperDialog> createState() => _AddPaperDialogState();
}

class _AddPaperDialogState extends State<_AddPaperDialog> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _year = TextEditingController(
    text: DateTime.now().year.toString(),
  );
  String _subject = kSscSubjectPatterns.first.name;
  bool _showTitleError = false;

  @override
  void dispose() {
    _title.dispose();
    _year.dispose();
    super.dispose();
  }

  String? get _titleError {
    if (!_showTitleError) {
      return null;
    }
    return _title.text.trim().isEmpty ? 'Enter a paper title.' : null;
  }

  bool get _valid =>
      _title.text.trim().isNotEmpty && paperYearError(_year.text) == null;

  void _choose(AddPaperSource source) {
    setState(() => _showTitleError = true);
    if (!_valid) {
      return;
    }
    Navigator.of(context).pop(
      AddPaperRequest(
        title: _title.text.trim(),
        subject: _subject,
        year: _year.text.trim(),
        source: source,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? yearError = paperYearError(_year.text);
    return Dialog(
      backgroundColor: TdColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TdRadius.card),
        side: const BorderSide(color: TdColors.hairline),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(TdSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const TdText(
              'Add a Paper',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: TdColors.textPrimary,
              ),
            ),
            const SizedBox(height: TdSpace.md),
            TextField(
              key: const ValueKey<String>('add-paper-title'),
              controller: _title,
              onChanged: (String _) => setState(() {}),
              decoration: InputDecoration(
                labelText: context.tr('Paper Title'),
                errorText: _titleError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: TdSpace.md),
            DropdownButtonFormField<String>(
              key: const ValueKey<String>('add-paper-subject'),
              initialValue: _subject,
              decoration: InputDecoration(
                labelText: context.tr('Subject'),
                border: const OutlineInputBorder(),
              ),
              items: <DropdownMenuItem<String>>[
                for (final SscSubjectPattern p in kSscSubjectPatterns)
                  DropdownMenuItem<String>(
                    value: p.name,
                    child: TdText(p.name),
                  ),
              ],
              onChanged: (String? v) {
                if (v != null) {
                  setState(() => _subject = v);
                }
              },
            ),
            const SizedBox(height: TdSpace.md),
            TextField(
              key: const ValueKey<String>('add-paper-year'),
              controller: _year,
              keyboardType: TextInputType.number,
              onChanged: (String _) => setState(() {}),
              decoration: InputDecoration(
                labelText: context.tr('Year'),
                errorText: yearError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: TdSpace.lg),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey<String>('add-paper-photos'),
                    onPressed: () => _choose(AddPaperSource.photos),
                    icon: const PhosphorIcon(PhosphorIconsRegular.image),
                    label: const TdText('From Photos'),
                  ),
                ),
                const SizedBox(width: TdSpace.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey<String>('add-paper-pdf'),
                    onPressed: () => _choose(AddPaperSource.pdf),
                    icon: const PhosphorIcon(PhosphorIconsRegular.filePdf),
                    label: const TdText('From PDF'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: TdSpace.sm),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const TdText('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
