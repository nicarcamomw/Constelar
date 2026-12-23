import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart';

/// The color a cover is of, made to be read on [ground]: what a ficha's
/// buttons and glows wear instead of the app's own. [rgba] is the picture,
/// small (a few dozen pixels across is plenty).
///
/// Null for one with no color to speak of (black and white, a grey box):
/// the page then keeps the app's.
Color? coverColor(Uint8List rgba, {required Color ground}) {
  const bins = 24;
  // How much of each hue there is, the vivid counting for more than the
  // washed out: a small red sword on a brown field wins over the field only
  // if it's vivid enough to be what the eye goes to.
  final weight = List<double>.filled(bins, 0);
  final x = List<double>.filled(bins, 0);
  final y = List<double>.filled(bins, 0);
  final saturation = List<double>.filled(bins, 0);
  var seen = 0;
  var chroma = 0.0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] < 128) continue;
    seen++;
    final r = rgba[i] / 255, g = rgba[i + 1] / 255, b = rgba[i + 2] / 255;
    final top = math.max(r, math.max(g, b));
    final c = top - math.min(r, math.min(g, b));
    chroma += c;
    // Near black, near grey: no hue the eye would name.
    if (c < 0.12) continue;
    final hue =
        60 *
        (top == r
            ? ((g - b) / c) % 6
            : top == g
            ? (b - r) / c + 2
            : (r - g) / c + 4);
    final w = c * c;
    final at = hue ~/ (360 / bins) % bins;
    final angle = hue * math.pi / 180;
    weight[at] += w;
    x[at] += w * math.cos(angle);
    y[at] += w * math.sin(angle);
    saturation[at] += w * c / top;
  }
  if (seen == 0 || chroma / seen < 0.05) return null;

  // The hue with the most around it: one split between two neighbours
  // isn't two weak ones.
  double around(List<double> of, int i) =>
      of[i] + (of[(i + 1) % bins] + of[(i + bins - 1) % bins]) / 2;
  var best = 0;
  for (var i = 1; i < bins; i++) {
    if (around(weight, i) > around(weight, best)) best = i;
  }
  final total = around(weight, best);
  if (total / seen < 0.004) return null;
  final hue =
      (math.atan2(around(y, best), around(x, best)) * 180 / math.pi + 360) %
      360;

  // Its hue, as light as it takes to be read: small words in it on the
  // page's dark, and dark words on a button of it.
  final s = (around(saturation, best) / total).clamp(0.45, 0.88);
  final dark = ground.computeLuminance() + 0.05;
  var color = HSLColor.fromAHSL(1, hue, s, 0.62).toColor();
  for (var l = 0.64; l <= 0.86; l += 0.02) {
    if ((color.computeLuminance() + 0.05) / dark >= 7) break;
    color = HSLColor.fromAHSL(1, hue, s, l).toColor();
  }
  return color;
}
