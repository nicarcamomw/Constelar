import 'package:flutter/widgets.dart';

import 'sky/baked_paint.dart';

/// An icon with a soft light around it, the light painted once and then
/// only drawn. A shadow on a glyph is a real blur, worked out again on
/// every frame the screen moves (the sky alone moves it 30 times a second),
/// and a row of rating stars has five of them; this is one picture per
/// icon and size, baked in white and drawn in any color.
class GlowIcon extends StatelessWidget {
  const GlowIcon(
    this.icon, {
    super.key,
    required this.size,
    required this.color,
    this.glow,
    this.blur = 12,
    this.semanticLabel,
  });

  final IconData icon;
  final double size;
  final Color color;

  /// The light's color; none, no light.
  final Color? glow;

  /// As a [Shadow]'s blurRadius.
  final double blur;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final glyph = Icon(
      icon,
      size: size,
      color: color,
      semanticLabel: semanticLabel,
    );
    final light = glow;
    if (light == null || light.a == 0) return glyph;
    return Stack(
      // On its light also where it's given more room than it takes.
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: BakedPaint(
              painter: _IconGlowPainter(icon, size, blur),
              bleed: blur * 1.5,
              maxScale: 1,
              tint: light,
              cacheKey: (
                'glowIcon',
                icon.codePoint,
                icon.fontFamily,
                icon.fontPackage,
                size,
                blur,
              ),
            ),
          ),
        ),
        glyph,
      ],
    );
  }
}

class _IconGlowPainter extends CustomPainter {
  _IconGlowPainter(this.icon, this.size, this.blur);

  final IconData icon;
  final double size;
  final double blur;

  @override
  void paint(Canvas canvas, Size box) {
    final text = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          inherit: false,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontFamilyFallback: icon.fontFamilyFallback,
          fontSize: size,
          height: 1,
          color: const Color(0x00FFFFFF),
          shadows: [Shadow(color: const Color(0xFFFFFFFF), blurRadius: blur)],
        ),
      ),
    )..layout();
    text.paint(
      canvas,
      Offset((box.width - text.width) / 2, (box.height - text.height) / 2),
    );
    text.dispose();
  }

  @override
  bool shouldRepaint(_IconGlowPainter old) =>
      old.icon != icon || old.size != size || old.blur != blur;
}

/// One line of text with a soft light behind it, the light painted once
/// (and again only when the text changes) instead of blurred on every
/// frame.
class GlowText extends StatelessWidget {
  const GlowText(
    this.text, {
    super.key,
    required this.style,
    required this.glow,
    this.blur = 16,
    this.textAlign,
  });

  final String text;
  final TextStyle style;
  final Color glow;
  final double blur;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final merged = DefaultTextStyle.of(context).style.merge(style);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: BakedPaint(
              painter: _TextGlowPainter(
                text,
                merged,
                blur,
                textAlign ?? TextAlign.start,
                scaler,
              ),
              bleed: blur * 1.5,
              maxScale: 1,
              tint: glow,
            ),
          ),
        ),
        Text(text, style: merged, textAlign: textAlign),
      ],
    );
  }
}

class _TextGlowPainter extends CustomPainter {
  _TextGlowPainter(this.text, this.style, this.blur, this.align, this.scaler);

  final String text;
  final TextStyle style;
  final double blur;
  final TextAlign align;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size box) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: align,
      textScaler: scaler,
      text: TextSpan(
        text: text,
        style: style.copyWith(
          color: const Color(0x00FFFFFF),
          foreground: null,
          shadows: [Shadow(color: const Color(0xFFFFFFFF), blurRadius: blur)],
        ),
      ),
    )..layout(minWidth: box.width, maxWidth: box.width);
    painter.paint(canvas, Offset.zero);
    painter.dispose();
  }

  @override
  bool shouldRepaint(_TextGlowPainter old) =>
      old.text != text ||
      old.style != style ||
      old.blur != blur ||
      old.align != align ||
      old.scaler != scaler;
}
