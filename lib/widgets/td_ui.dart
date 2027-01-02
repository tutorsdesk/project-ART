// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';
import 'td_text.dart';

/// Solid white, 1px hairline, 16px radius surface. The only card style.
class TdCard extends StatelessWidget {
  const TdCard({
    required this.child,
    this.padding = const EdgeInsets.all(TdSpace.md),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TdColors.surface,
        borderRadius: BorderRadius.circular(TdRadius.card),
        border: Border.all(color: TdColors.hairline),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// The single solid emerald primary button allowed per screen.
class TdPrimaryButton extends StatelessWidget {
  const TdPrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: TdColors.emerald,
          foregroundColor: TdColors.surface,
          disabledBackgroundColor: TdColors.hairline,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TdRadius.control),
          ),
        ),
        onPressed: onPressed,
        child: TdText(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Neutral secondary action: white surface, hairline border, emerald text.
class TdSecondaryButton extends StatelessWidget {
  const TdSecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: TdColors.emerald,
          backgroundColor: TdColors.surface,
          side: const BorderSide(color: TdColors.hairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TdRadius.control),
          ),
        ),
        onPressed: onPressed,
        child: TdText(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Amber "needs review" banner used for unclear OMR marks.
class TdReviewBanner extends StatelessWidget {
  const TdReviewBanner({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TdColors.reviewFill,
        borderRadius: BorderRadius.circular(TdRadius.control),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TdSpace.md,
          vertical: TdSpace.sm,
        ),
        child: TdText(
          message,
          style: const TextStyle(color: TdColors.reviewInk),
        ),
      ),
    );
  }
}
