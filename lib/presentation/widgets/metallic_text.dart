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
    Color(0xFFB0602A), // copper
    Color(0xFFFFC27A), // bright band
    Color(0xFFE8843A), // orange
    Color(0xFFFFE0B0), // highlight
    Color(0xFFD9772F),
    Color(0xFFFFB866),
    Color(0xFFA9582A),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final width = c.maxWidth.isFinite ? c.maxWidth : 320.0;
      return SizedBox(
        width: width,
        child: StillRaster(
          bleed: 16,
          child: Text(
            text,
            textAlign: align,
            style:
                AppFonts.ui(
                  size: size,
                  weight: FontWeight.w600,
                  letterSpacing: label ? 1.4 : 0.3,
                ).copyWith(
                  fontStyle: label ? FontStyle.normal : FontStyle.italic,
                  foreground: Paint()
                    ..shader =
                        LinearGradient(
                          begin: const Alignment(-1, -0.6),
                          end: const Alignment(1, 0.6),
                          colors: _metal,
                        ).createShader(switch ((
                          label,
                          align == TextAlign.center,
                        )) {
                          (true, true) => Rect.fromLTWH(
                            width * 0.3,
                            0,
                            width * 0.4,
                            size,
                          ),
                          (true, false) => Rect.fromLTWH(
                            0,
                            0,
                            width * 0.7,
                            size,
                          ),
                          _ => Rect.fromLTWH(
                            width * 0.08,
                            0,
                            width * 0.84,
                            size,
                          ),
                        }),
                  shadows: const [
                    Shadow(color: Color(0x66FF8A3D), blurRadius: 10),
                  ],
                ),
          ),
        ),
      );
    },
  );
}
