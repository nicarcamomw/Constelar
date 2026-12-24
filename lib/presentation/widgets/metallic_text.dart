import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/tokens.dart';
import 'still_raster.dart';

/// A line in warm metal: copper and orange with bright bands, as if light
/// ran across it. The gradient is the letters' own paint and nothing moves:
/// it's drawn once, with the glow behind it, and then only laid.
class MetallicText extends StatelessWidget {
  const MetallicText(
    this.text, {
    super.key,
    this.size = AppFontSize.caption,
    this.label = false,
    this.align = TextAlign.center,
  });

  final String text;
  final double size;

  /// As a small heading: upright and spaced, the metal running across
  /// the word alone rather than the whole width.
  final bool label;

  /// Centered, or from the start (a section's heading).
  final TextAlign align;

  static const _metal = [
    Color(0xFFD07B40), // copper, light enough to be read on Sunny's glass
    Color(0xFFFFC27A), // bright band
    Color(0xFFE8843A), // orange
    Color(0xFFFFE0B0), // highlight
    Color(0xFFD9772F),
    Color(0xFFFFB866),
    Color(0xFFCC7539),
  ];

  /// How wide the words are on one line, within [room]: the metal runs from
  /// their first letter to their last. Over a set part of the width, a long
  /// line had its ends all in the darkest copper.
  double _wordsWide(BuildContext context, TextStyle style, double room) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final wide = math.min(tp.width, room);
    tp.dispose();
    return wide;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final width = c.maxWidth.isFinite ? c.maxWidth : 320.0;
      final style = AppFonts.ui(
        size: size,
        weight: FontWeight.w600,
        letterSpacing: label ? 1.4 : 0.3,
      );
      final wide = label ? _wordsWide(context, style, width) : width * 0.84;
      return SizedBox(
        width: width,
        child: StillRaster(
          bleed: 16,
          child: Text(
            text,
            textAlign: align,
            style: style.copyWith(
              fontStyle: label ? FontStyle.normal : FontStyle.italic,
              foreground: Paint()
                ..shader =
                    LinearGradient(
                      begin: const Alignment(-1, -0.6),
                      end: const Alignment(1, 0.6),
                      colors: _metal,
                    ).createShader(
                      Rect.fromLTWH(
                        label && align != TextAlign.center
                            ? 0
                            : (width - wide) / 2,
                        0,
                        wide,
                        size,
                      ),
                    ),
              shadows: const [Shadow(color: Color(0x66FF8A3D), blurRadius: 10)],
            ),
          ),
        ),
      );
    },
  );
}
