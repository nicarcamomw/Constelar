import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart';

/// The GPU program that draws painted glass in one pass
/// (`shaders/glass.frag`), loaded once. Null until it loads, or if the
/// phone can't run it: then glass is drawn on the canvas, layer by layer,
/// the same to the eye.
abstract final class GlassShader {
  static ui.FragmentShader? _shader;
  static Future<void>? _loading;

  /// One for every card: what each draw sets on it is kept with that draw.
  static ui.FragmentShader? get shader => _shader;

  static Future<void> load() => _loading ??= () async {
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
      _shader = program.fragmentShader();
      _warm();
    } catch (_) {
      _shader = null;
    }
  }();

  /// Draws it once, out of sight and tiny, waited for: the GPU builds a
  /// program the first time it draws with it, and the first card on screen
  /// would pay for that.
  static void _warm() {
    final shader = _shader;
    if (shader == null) return;
    for (var i = 0; i < floats; i++) {
      shader.setFloat(i, 1);
    }
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
        .drawRect(const Rect.fromLTWH(0, 0, 8, 8), Paint()..shader = shader);
    final picture = recorder.endRecording();
    picture
        .toImage(8, 8)
        .then((image) => image.dispose(), onError: (_) {})
        .whenComplete(picture.dispose);
  }

  /// How many floats it takes.
  static const floats = 39;

  /// How soft a card's glow is, as [BoxShadow] works it out from its
  /// blur radius.
  static double sigmaOf(double blurRadius) =>
      Shadow.convertRadiusToSigma(blurRadius);

  @visibleForTesting
  static void forget() {
    _shader = null;
    _loading = null;
  }
}
