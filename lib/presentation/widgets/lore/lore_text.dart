import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';

/// A paragraph of the lore, to read. The songs of the Coros are written on
/// one line with a slash between verses; here each verse gets its own.
class LoreText extends StatelessWidget {
  const LoreText(this.text, {super.key, this.height = 1.65, this.color});
  final String text;
  final double height;

  /// The words' own; moonlight if none is given.
  final Color? color;

  static final _song = RegExp('^[«“\u300C]');

  @override
  Widget build(BuildContext context) {
    final verses = _song.hasMatch(text) && text.contains(' / ');
    final style = AppFonts.ui(
      size: AppFontSize.bodyLg + 1,
      color: color ?? AppColors.luna.withValues(alpha: 0.85),
      height: height,
    );
    return Text(
      verses ? text.replaceAll(' / ', '\n') : text,
      style: verses ? style.copyWith(fontStyle: FontStyle.italic) : style,
    );
  }
}
