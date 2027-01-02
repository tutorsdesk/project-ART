import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/localization.dart';
import '../../data/omr_batch_store.dart';
import '../../omr/omr_batch.dart';
import '../../omr/omr_report.dart';
import '../../omr/omr_scanner.dart';
import '../../roster/om_roster.dart';
import '../../theme/design_tokens.dart';
import '../../widgets/td_text.dart';
import '../../widgets/td_top_bar.dart';
import '../../widgets/td_ui.dart';
import 'batch_summary_screen.dart';
import 'scan_common.dart';
import 'scan_frame.dart';
import 'sheet_capture.dart';
import 'sitting_setup_sheet.dart';

/// Rapid-fire OMR scan. Camera-first on Android; Windows and web import
/// photos from disk.
class ScanScreen extends StatefulWidget {
  const ScanScreen({
    this.store = const PrefsOmrBatchStore(),
    this.rosters = const PrefsRosterStore(),
    this.capture = pickSheetBytes,
    this.scanner = runSheetScan,
    this.cameraAvailable,
    super.key,
  });

  final OmrBatchStore store;
  final RosterStore rosters;
  final SheetCapture capture;
  final SheetScanner scanner;

  /// Null uses the platform default. Tests pass true or false.
  final bool? cameraAvailable;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  OmBatchSession? _session;
  List<OmRoster> _rosters = <OmRoster>[];
  ScannedSheet? _last;
  bool _loading = true;
  bool _busy = false;
  bool _auto = false;
  String? _warning;
  String? _error;

  bool get _camera => widget.cameraAvailable ?? cameraCaptureSupported;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final OmBatchSession? s = await widget.store.loadActive();
    final List<OmRoster> rosters = await loadRostersSafe(widget.rosters);
    if (!mounted) {
      return;
    }
    setState(() {
      _session = s;
      _rosters = rosters;
      _last = (s == null || s.sheets.isEmpty) ? null : s.sheets.last;
      _loading = false;
    });
  }

  Future<void> _openSetup() async {
    final OmBatchSession? edited = await showSittingSetup(
      context,
      rosters: _rosters,
      existing: _session,
    );
    if (!mounted || edited == null) {
      return;
    }
    await widget.store.saveActive(edited);
    if (!mounted) {
      return;
    }
    setState(() => _session = edited);
  }

  /// Archives the current sitting (so Results keeps it) and clears it.
  Future<void> _startNew() async {
    final OmBatchSession? s = _session;
    if (s != null && s.sheets.isNotEmpty) {
      await widget.store.archive(s);
    }
    await widget.store.clearActive();
    if (!mounted) {
      return;
    }
    setState(() {
      _session = null;
      _last = null;
      _warning = null;
      _error = null;
    });
    await _openSetup();
  }

  Future<void> _capture(ScanSource source, {bool rescan = false}) async {
    if (_session == null || _busy) {
      return;
    }
    final Uint8List? bytes = await widget.capture(source);
    if (!mounted || bytes == null) {
      return;
    }
    final OmBatchSession current = _session!;
    setState(() {
      _busy = true;
      _warning = null;
      _error = null;
    });
    final OmrSheetResult? result = await _runScan(bytes, current);
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    if (result == null) {
      setState(() => _error = 'Could not read this photo. Try again.');
      return;
    }
    if (result.countMismatch) {
      setState(() {
        _warning = 'This sheet has ${result.detectedQuestionCount} questions, '
            'but this sitting is ${current.questionCount}Q.';
      });
      return;
    }
    final String id = (rescan && _last != null) ? _last!.id : newBatchId();
    final ScannedSheet? sheet = sheetFromScan(result, id);
    if (sheet == null) {
      setState(() => _error = _statusMessage(result.status));
      return;
    }
    final OmBatchSession next = current.replacingSheet(sheet);
    await widget.store.saveActive(next);
    if (!mounted) {
      return;
    }
    setState(() {
      _session = next;
      _last = sheet;
    });
    if (_auto && _camera && !rescan) {
      unawaited(_capture(ScanSource.camera));
    }
  }

  /// Grades one photo. Returns null when the scanner itself throws.
  Future<OmrSheetResult?> _runScan(Uint8List bytes, OmBatchSession s) async {
    try {
      return await widget.scanner(bytes, s.questionCount);
    } on Object {
      return null;
    }
  }

  String _statusMessage(OmrScanStatus status) {
    switch (status) {
      case OmrScanStatus.ok:
        return 'Scanned.';
      case OmrScanStatus.decodeFailed:
        return 'Could not open this photo. Try a clearer image.';
      case OmrScanStatus.sheetNotFound:
        return 'Sheet corners not found. Fill the frame with the sheet.';
      case OmrScanStatus.orientationFailed:
        return 'Could not orient the sheet. Retake the photo.';
      case OmrScanStatus.bareSheet:
        return 'No marks found. Check that the sheet was filled in.';
    }
  }

  Future<void> _done() async {
    final OmBatchSession? s = _session;
    if (s == null) {
      return;
    }
    if (s.sheets.isEmpty) {
      Navigator.of(context).maybePop();
      return;
    }
    await widget.store.archive(s);
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => BatchSummaryScreen(
          store: widget.store,
          rosters: widget.rosters,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TdColors.scaffold,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: TdColors.emerald),
              )
            : (_session == null ? _emptyState() : _scanBody()),
      ),
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.all(TdSpace.md),
      child: Column(
        children: <Widget>[
          const TdTopBar(title: 'Scan OMR'),
          const Spacer(),
          const TdText(
            'No sitting open. Start one to set the exam and answer key.',
            textAlign: TextAlign.center,
            style: TextStyle(color: TdColors.textSecondary),
          ),
          const SizedBox(height: TdSpace.md),
          TdPrimaryButton(label: 'Start sitting', onPressed: _openSetup),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _scanBody() {
    final OmBatchSession s = _session!;
    final bool canCapture = _camera;
    return Column(
      children: <Widget>[
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(TdSpace.md),
            child: ScanFrame(
              pill: _examPill(s),
              counter: _counterPill(s),
              hint: canCapture
                  ? 'Fill the frame with one sheet'
                  : 'Import a sheet photo to grade it',
            ),
          ),
        ),
        if (_warning != null)
          _WarningBar(
            message: _warning!,
            onRescan: () => _capture(
              canCapture ? ScanSource.camera : ScanSource.gallery,
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: TdSpace.md),
            child: TdText(
              _error!,
              style: const TextStyle(color: TdColors.destructive),
            ),
          ),
        if (_last != null)
          _ScoreToast(
            sheet: _last!,
            session: s,
            roster: rosterById(_rosters, s.rosterId),
            busy: _busy,
            onRescan: () => _capture(
              canCapture ? ScanSource.camera : ScanSource.gallery,
              rescan: true,
            ),
          ),
        _controls(canCapture),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            TdSpace.md,
            0,
            TdSpace.md,
            TdSpace.md,
          ),
          child: TdPrimaryButton(label: 'Done', onPressed: _done),
        ),
      ],
    );
  }

  Widget _examPill(OmBatchSession s) {
    return PopupMenuButton<String>(
      tooltip: context.tr('Sitting options'),
      onSelected: (String v) {
        if (v == 'edit') {
          unawaited(_openSetup());
        } else {
          unawaited(_startNew());
        }
      },
      itemBuilder: (BuildContext _) => const <PopupMenuEntry<String>>[
        PopupMenuItem<String>(value: 'edit', child: TdText('Edit sitting')),
        PopupMenuItem<String>(
          value: 'new',
          child: TdText('Start new sitting'),
        ),
      ],
      child: _Pill(
        label: '${s.title} ${s.questionCount}Q ▾',
        background: const Color(0xCCFFFFFF),
        ink: TdColors.textPrimary,
      ),
    );
  }

  Widget _counterPill(OmBatchSession s) {
    return _Pill(
      label: '${s.scanned} Scanned',
      background: TdColors.emerald,
      ink: Colors.white,
    );
  }

  Widget _controls(bool canCapture) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(TdSpace.md, 0, TdSpace.md, TdSpace.sm),
      child: Row(
        children: <Widget>[
          if (canCapture)
            SegmentedButton<bool>(
              segments: const <ButtonSegment<bool>>[
                ButtonSegment<bool>(value: false, label: TdText('Batch')),
                ButtonSegment<bool>(value: true, label: TdText('Auto')),
              ],
              selected: <bool>{_auto},
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: TdColors.mint,
                selectedForegroundColor: TdColors.emerald,
              ),
              onSelectionChanged: (Set<bool> v) {
                setState(() => _auto = v.first);
              },
            ),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _capture(ScanSource.gallery),
            icon: const PhosphorIcon(PhosphorIconsRegular.image),
            label: const TdText('Gallery'),
          ),
          if (canCapture) ...<Widget>[
            const SizedBox(width: TdSpace.sm),
            IconButton.outlined(
              tooltip: context.tr('Capture sheet'),
              onPressed: _busy ? null : () => _capture(ScanSource.camera),
              icon: const PhosphorIcon(
                PhosphorIconsRegular.camera,
                color: TdColors.emerald,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Name for the toast headline. Without a roster it says "Student".
String _headline(OmRoster? roster, String name) {
  if (roster == null) {
    return 'Student';
  }
  return name.isEmpty ? 'Not in roster' : name;
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.background,
    required this.ink,
  });

  final String label;
  final Color background;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(TdRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: TdText(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
        ),
      ),
    );
  }
}

class _WarningBar extends StatelessWidget {
  const _WarningBar({required this.message, required this.onRescan});

  final String message;
  final VoidCallback onRescan;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(TdSpace.md, 0, TdSpace.md, TdSpace.sm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: TdColors.reviewFill,
          borderRadius: BorderRadius.circular(TdRadius.control),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TdSpace.md,
            TdSpace.sm,
            TdSpace.sm,
            TdSpace.sm,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TdText(
                  message,
                  style: const TextStyle(
                    fontSize: 13,
                    color: TdColors.reviewInk,
                  ),
                ),
              ),
              TextButton(onPressed: onRescan, child: const TdText('Rescan')),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreToast extends StatelessWidget {
  const _ScoreToast({
    required this.sheet,
    required this.session,
    required this.roster,
    required this.busy,
    required this.onRescan,
  });

  final ScannedSheet sheet;
  final OmBatchSession session;
  final OmRoster? roster;
  final bool busy;
  final VoidCallback onRescan;

  @override
  Widget build(BuildContext context) {
    final int? percent = percentScore(sheet, session.answerKey);
    final bool clear = sheet.unclearCount == 0;
    final String name = rosterNameFor(roster, sheet.roll);
    final String headline = _headline(roster, name);
    return Padding(
      padding: const EdgeInsets.fromLTRB(TdSpace.md, 0, TdSpace.md, TdSpace.sm),
      child: TdCard(
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  TdText(
                    headline,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: TdColors.textPrimary,
                    ),
                  ),
                  TdText(
                    'Roll ${sheet.roll}',
                    style: const TextStyle(color: TdColors.textSecondary),
                  ),
                ],
              ),
            ),
            TdPill(
              label: percentText(percent),
              ink: clear ? TdColors.emerald : TdColors.reviewInk,
              fill: clear ? TdColors.mint : TdColors.reviewFill,
            ),
            const SizedBox(width: TdSpace.sm),
            TextButton(
              onPressed: busy ? null : onRescan,
              child: const TdText('Rescan'),
            ),
          ],
        ),
      ),
    );
  }
}
