// Material is still the widget library used by this app. The deprecation
// notice points at a package this project does not depend on yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/localization.dart';
import '../theme/design_tokens.dart';
import 'td_text.dart';

/// Flat screen header: optional back arrow, title with subtitle, and an
/// optional trailing widget such as a status pill.
class TdTopBar extends StatelessWidget {
  const TdTopBar({
    required this.title,
    this.subtitle = '',
    this.trailing,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final bool canPop = Navigator.of(context).canPop();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TdSpace.xs,
        TdSpace.sm,
        TdSpace.md,
        TdSpace.sm,
      ),
      child: Row(
        children: <Widget>[
          if (canPop)
            IconButton(
              tooltip: context.tr('Back'),
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const PhosphorIcon(
                PhosphorIconsRegular.arrowLeft,
                color: TdColors.emerald,
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TdText(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: TdColors.textPrimary,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  TdText(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: TdColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: TdSpace.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Small status pill used in headers and rows. Flat fill, no border.
class TdPill extends StatelessWidget {
  const TdPill({
    required this.label,
    required this.ink,
    required this.fill,
    super.key,
  });

  final String label;
  final Color ink;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(TdRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
