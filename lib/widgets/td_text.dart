import 'package:flutter/material.dart';

import '../core/localization.dart';

/// A [Text] that shows its English [text] in the current UI language. It is
/// const-constructible, so it can sit inside const trees, and it rebuilds
/// when the language changes.
class TdText extends StatelessWidget {
  const TdText(
    this.text, {
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    super.key,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) {
    return Text(
      context.tr(text),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
    );
  }
}
