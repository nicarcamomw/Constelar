import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/tokens.dart';

/// The streak's ember as a picture for a phone notice: the flame lit over a
/// warm night, and the days under it. The last call burns redder. Made once
/// for each length and kept: what's scheduled again reuses it.
class EmberPicture {
  EmberPicture._();

  /// Side in pixels: what Android shows a notice's picture at, on the
  /// densest screens.
  static const side = 192;

  static final _made = <String, Uint8List>{};

  static Future<Uint8List> of(int days, {bool last = false}) async {
    final key = '$days${last ? 'L' : ''}';
    if (_made[key] case final png?) return png;
    final picture = paint(days, last: last);
    final image = await picture.toImage(side, side);
    picture.dispose();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final png = data!.buffer.asUint8List();
    if (_made.length > 16) _made.clear();
    return _made[key] = png;
  }

  /// The drawing itself, [side] pixels square.
  static ui.Picture paint(int days, {bool last = false}) {
    const s = side * 1.0;
    const c = Offset(s / 2, s / 2);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final hot = last ? SunnyColors.alba : SunnyColors.solDeep;

    // A warm night, round: Android cuts it to a circle anyway.
    canvas.drawCircle(
      c,
      s / 2,
      Paint()
        ..shader = ui.Gradient.radial(c.translate(0, -s * 0.08), s * 0.62, [
          Color.lerp(SunnyColors.arrebol, hot, 0.22)!,
          SunnyColors.ocaso,
        ]),
    );
    // The ember's glow.
    final glowAt = c.translate(0, -s * 0.07);
    canvas.drawCircle(
      glowAt,
      s * 0.4,
      Paint()
        ..shader = ui.Gradient.radial(glowAt, s * 0.4, [
          hot.withValues(alpha: 0.6),
          hot.withValues(alpha: 0),
        ]),
    );
    // A few sparks rising.
    final spark = Paint();
    final rnd = math.Random(days);
    for (var i = 0; i < 7; i++) {
      final a = -math.pi / 2 + (rnd.nextDouble() - 0.5) * 1.6;
      final r = s * (0.24 + rnd.nextDouble() * 0.16);
      spark.color = SunnyColors.corazon.withValues(
        alpha: 0.35 + rnd.nextDouble() * 0.5,
      );
      canvas.drawCircle(
        glowAt + Offset(math.cos(a), math.sin(a)) * r,
        s * (0.006 + rnd.nextDouble() * 0.008),
        spark,
      );
    }
    // The flame: the app's own, lit from its heart.
    const flame = Icons.local_fire_department_rounded;
    final size = s * 0.54;
    final flameTop = s * 0.1;
    final glyph = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(flame.codePoint),
        style: TextStyle(
          fontFamily: flame.fontFamily,
          package: flame.fontPackage,
          fontSize: size,
          height: 1,
          foreground: Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, flameTop + size),
              Offset(0, flameTop),
              [SunnyColors.corazon, SunnyColors.sol, hot],
              const [0, 0.45, 1],
            ),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    glyph.paint(canvas, Offset((s - glyph.width) / 2, flameTop));
    glyph.dispose();
    // The days, under it.
    final count = TextPainter(
      text: TextSpan(
        text: '$days',
        style: TextStyle(
          fontFamily: GoogleFonts.inter(fontWeight: FontWeight.w700).fontFamily,
          fontWeight: FontWeight.w700,
          fontSize: s * (days >= 100 ? 0.2 : 0.24),
          height: 1,
          color: SunnyColors.corazon,
          shadows: [Shadow(color: hot, blurRadius: s * 0.05)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    count.paint(canvas, Offset((s - count.width) / 2, s * 0.64));
    count.dispose();
    return recorder.endRecording();
  }
}
