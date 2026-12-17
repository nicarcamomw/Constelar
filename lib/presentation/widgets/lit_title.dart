import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';

/// A title under a cover, in two lines at most. One already yours lights
/// its first letters in its status' color ([lit]: the sun's gold once
/// seen), fading into the title's own as the name goes on, as CONSTELAR's
/// light does at its other end: at a glance, what's kept and how.
class LitTitle extends StatelessWidget {
  const LitTitle(this.text, {super.key, this.lit});

  final String text;

  /// The color its first letters take; plain without one.
  final Color? lit;

  static const _size = AppFontSize.body;
  static const _height = 1.2;

  @override
  Widget build(BuildContext context) {
    final lit = this.lit;
    if (lit == null) {
      return Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppFonts.ui(
          size: _size,
          weight: FontWeight.w600,
          height: _height,
        ),
      );
    }
    final lines = MediaQuery.textScalerOf(context).scale(_size) * _height * 2;
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth.isFinite ? c.maxWidth : 120.0;
        return Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.ui(
            size: _size,
            weight: FontWeight.w600,
            height: _height,
            // Across, a little downward: the first word lit, the light gone
            // before the second line.
            foreground: Paint()
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [lit, lit, AppColors.luna],
                stops: const [0, 0.16, 0.5],
              ).createShader(Rect.fromLTWH(0, 0, width, lines)),
          ),
        );
      },
    );
  }
}
