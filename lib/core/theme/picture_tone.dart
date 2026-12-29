import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart';

/// The color a picture leaves in the eye, from its pixels ([rgba], four
/// bytes each; a few hundred are plenty): the hue there's most of, weighed
/// by how vivid it is, as a light of one brightness whatever the picture's.
/// How strong it is goes in its opacity. Null for one with no color to
/// speak of (black and white, a snowfield).
Color? pictureTone(Uint8List rgba) {
  const bins = 24;
  final weight = List.filled(bins, 0.0);
  final x = List.filled(bins, 0.0), y = List.filled(bins, 0.0);
  final pixels = rgba.length ~/ 4;
  if (pixels == 0) return null;
  for (var p = 0; p < pixels; p++) {
    final r = rgba[p * 4] / 255,
        g = rgba[p * 4 + 1] / 255,
        b = rgba[p * 4 + 2] / 255;
    final top = math.max(r, math.max(g, b));
    final chroma = top - math.min(r, math.min(g, b));
    // Too dark, or too gray, for its hue to be seen.
    if (chroma < 0.06 || top < 0.1) continue;
    final sixth = top == r
        ? ((g - b) / chroma) % 6
        : top == g
        ? (b - r) / chroma + 2
        : (r - g) / chroma + 4;
    final angle = sixth * math.pi / 3;
    final bin = (sixth * bins / 6).floor() % bins;
    weight[bin] += chroma;
    x[bin] += math.cos(angle) * chroma;
    y[bin] += math.sin(angle) * chroma;
  }
  // Each with the two beside it: a hue on the edge of two counts whole.
  double around(List<double> of, int i) =>
      of[(i + bins - 1) % bins] + of[i] + of[(i + 1) % bins];
  var best = 0;
  for (var i = 1; i < bins; i++) {
    if (around(weight, i) > around(weight, best)) best = i;
  }
  final much = around(weight, best) / pixels;
  if (much < 0.015) return null;
  final hue =
      math.atan2(around(y, best), around(x, best)) * 180 / math.pi % 360;
  return HSLColor.fromAHSL(
    (0.4 + much * 4).clamp(0.4, 1.0),
    hue,
    0.65,
    0.5,
  ).toColor();
}
