import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/tokens.dart';

/// The streak's ember as a picture for a phone notice: the flame and the
/// days under it on a warm disc. The last call is pink. Made once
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

  /// The drawing itself, [side] pixels square: a warm disc (Android cuts
  /// it round anyway), the flame and the days in white, flat. No glow, no
  /// sparks: it sits beside the words as an app's mark does, as clear on
  /// a light shade as on a dark one.
  static ui.Picture paint(int days, {bool last = false}) {
    const s = side * 1.0;
    const c = Offset(s / 2, s / 2);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    // The last call of the night in its warning pink.
    final (top, bottom) = last
        ? (const Color(0xFFFF8FA9), const Color(0xFFE4486E))
        : (SunnyColors.sol, SunnyColors.solDeep);
    canvas.drawCircle(
      c,
      s / 2,
      Paint()
        ..shader = ui.Gradient.linear(const Offset(0, 0), const Offset(0, s), [
          top,
          bottom,
        ]),
    );

    // The flame over the days, the two centred as one.
    const flame = Icons.local_fire_department_rounded;
    final glyph = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(flame.codePoint),
        style: TextStyle(
          fontFamily: flame.fontFamily,
          package: flame.fontPackage,
          fontSize: s * 0.4,
          height: 1,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final count = TextPainter(
      text: TextSpan(
        text: '$days',
        style: TextStyle(
          fontFamily: GoogleFonts.inter(fontWeight: FontWeight.w700).fontFamily,
          fontWeight: FontWeight.w700,
          fontSize:
              s *
              (days >= 1000
                  ? 0.18
                  : days >= 100
                  ? 0.22
                  : 0.27),
          height: 1,
          letterSpacing: -s * 0.004,
          color: Colors.white,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // The glyph's box has air under the flame; the digits' line, above.
    final gap = -s * 0.01;
    final height = glyph.height + gap + count.height;
    final y = (s - height) / 2;
    glyph.paint(canvas, Offset((s - glyph.width) / 2, y));
    count.paint(canvas, Offset((s - count.width) / 2, y + glyph.height + gap));
    glyph.dispose();
    count.dispose();
    return recorder.endRecording();
  }
}
