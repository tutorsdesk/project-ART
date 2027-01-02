import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../theme/design_tokens.dart';
import 'td_text.dart';
import 'td_ui.dart';

/// Which failure the card describes. Offline means no connection; error
/// means something went wrong while loading.
enum TdStatusKind { offline, error }

/// Flat offline or error view: icon, title, message, and an optional Retry.
/// Passing [onRetry] null hides the button.
class TdStatusCard extends StatelessWidget {
  const TdStatusCard({
    required this.title,
    required this.message,
    this.kind = TdStatusKind.error,
    this.onRetry,
    super.key,
  });

  final String title;
  final String message;
  final TdStatusKind kind;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final bool offline = kind == TdStatusKind.offline;
    final Color iconFill = offline ? TdColors.mint : TdColors.gradeWrongFill;
    final Color iconInk = offline ? TdColors.emerald : TdColors.gradeWrong;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(TdSpace.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: TdCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: iconFill,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: PhosphorIcon(
                        offline
                            ? PhosphorIconsRegular.wifiSlash
                            : PhosphorIconsRegular.warningCircle,
                        color: iconInk,
                        size: 28,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: TdSpace.md),
                TdText(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: TdColors.textPrimary,
                  ),
                ),
                const SizedBox(height: TdSpace.xs),
                TdText(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: TdColors.textSecondary),
                ),
                if (onRetry != null) ...<Widget>[
                  const SizedBox(height: TdSpace.lg),
                  TdPrimaryButton(label: 'Retry', onPressed: onRetry),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
