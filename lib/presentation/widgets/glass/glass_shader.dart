import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The GPU program that draws painted glass in one pass
/// (`shaders/glass.frag`), loaded once as the app opens. Where it can't run,
/// [paint] says so and the glass is drawn with plain gradients.
abstract final class GlassShader {
  static ui.FragmentShader? _shader;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= () async {
    // One program for every sheet needs each draw to take its numbers as it
    // is asked for. The web reads them once the whole picture is done: every
    // sheet came out in the last one's shape.
    if (kIsWeb) return;
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
      _shader = program.fragmentShader();
    } catch (_) {
      _shader = null;
    }
  }();

  static final _paint = Paint();

  /// Draws a sheet of glass over [size]; false if it couldn't.
  static bool paint(
    Canvas canvas,
    Size size, {
    required double radius,
    required double pixelRatio,
    required Color veilTop,
    required Color veilBottom,
    required Color fillTop,
    required Color fillBottom,
    required Color glint,
    required Color rimTop,
    required Color rimFaint,
    required Color rimEnd,
  }) {
    // One for every sheet: a draw takes the numbers as they are then.
    final shader = _shader;
    if (shader == null) return false;
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, radius)
      ..setFloat(3, 1 / pixelRatio);
    var i = 4;
    for (final c in [
      veilTop,
      veilBottom,
      fillTop,
      fillBottom,
      glint,
      rimTop,
      rimFaint,
      rimEnd,
    ]) {
      shader
        ..setFloat(i++, c.r)
        ..setFloat(i++, c.g)
        ..setFloat(i++, c.b)
        ..setFloat(i++, c.a);
    }
    canvas.drawRect(Offset.zero & size, _paint..shader = shader);
    return true;
  }
}
