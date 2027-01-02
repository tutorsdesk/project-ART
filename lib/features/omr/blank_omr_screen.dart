// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:printing/printing.dart';

import '../../omr/omr_geometry.dart';
import '../../omr/omr_sheet_pdf.dart';
import '../../omr/omr_sheet_plan.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_feedback.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_ui.dart';
import 'blank_omr_preview.dart';

/// Blank OMR Sheet: pick 30/50/100 questions, preview the pink drop-out
/// master, then Share or Print. The QR code is off by default.
class BlankOmrScreen extends StatefulWidget {
  const BlankOmrScreen({super.key});

  @override
  State<BlankOmrScreen> createState() => _BlankOmrScreenState();
}

class _BlankOmrScreenState extends State<BlankOmrScreen> {
  static const List<int> _choices = <int>[15, 30, 50, 100];

  int _questionCount = 30;
  bool _includeQr = false;
  bool _busy = false;

  String get _paperToken => 'blank$_questionCount';

  Future<Uint8List> _buildPdf() {
    return generateBlankOmrSheetPdf(
      questionCount: _questionCount,
      includeQr: _includeQr,
      paperToken: _paperToken,
    );
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final Uint8List bytes = await _buildPdf();
      if (!mounted) {
        return;
      }
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'blank_omr_${_questionCount}q.pdf',
      );
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not share the sheet. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _print() async {
    setState(() => _busy = true);
    try {
      final Uint8List bytes = await _buildPdf();
      if (!mounted) {
        return;
      }
      await Printing.layoutPdf(
        name: 'blank_omr_${_questionCount}q',
        onLayout: (PdfPageFormat _) async => bytes,
      );
    } on Object {
      if (mounted) {
        showTdMessage(context, 'Could not print the sheet. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final OmrSheetPlan plan = buildOmrSheetPlan(
      _questionCount,
      includeQr: _includeQr,
      paperToken: _paperToken,
    );
    return Scaffold(
      appBar: AppBar(title: const TdText('Blank OMR Sheet')),
      body: ListView(
        padding: const EdgeInsets.all(TdSpace.md),
        children: <Widget>[
          SegmentedButton<int>(
            segments: <ButtonSegment<int>>[
              for (final int n in _choices)
                ButtonSegment<int>(value: n, label: TdText('$n Q')),
            ],
            selected: <int>{_questionCount},
            onSelectionChanged: _busy
                ? null
                : (Set<int> next) {
                    setState(() => _questionCount = next.first);
                  },
          ),
          const SizedBox(height: TdSpace.md),
          TdCard(
            padding: const EdgeInsets.all(TdSpace.sm),
            child: Center(
              child: SizedBox(
                height: 360,
                child: AspectRatio(
                  aspectRatio: OmrGeometry.pageWidth / OmrGeometry.pageHeight,
                  child: CustomPaint(
                    painter: BlankOmrPreviewPainter(plan),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: TdSpace.md),
          TdCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              title: const TdText('Include QR Code'),
              subtitle: const TdText(
                'Adds a td1 code to the header. Off by default.',
              ),
              value: _includeQr,
              onChanged:
                  _busy ? null : (bool v) => setState(() => _includeQr = v),
            ),
          ),
          const SizedBox(height: TdSpace.lg),
          TdPrimaryButton(
            label: 'Share',
            onPressed: _busy ? null : () => _share(),
          ),
          const SizedBox(height: TdSpace.sm),
          TdSecondaryButton(
            label: 'Print Master',
            onPressed: _busy ? null : () => _print(),
          ),
          const SizedBox(height: TdSpace.md),
          const Row(
            children: <Widget>[
              PhosphorIcon(
                PhosphorIconsRegular.printer,
                color: TdColors.textSecondary,
                size: 18,
              ),
              SizedBox(width: TdSpace.sm),
              Expanded(
                child: TdText(
                  'Print on A4 at 100% scale. '
                  'Pink drop-out ink is invisible to the scanner.',
                  style: TextStyle(color: TdColors.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
