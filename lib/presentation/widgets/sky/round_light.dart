import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'glow_batch.dart';

/// A round light that changes on every frame of an animation: a small mesh
/// of rings, each so far out and so strong, one shade into the next. A
/// gradient would be made anew on every one of those frames, by the phone's
/// busiest hand: under the wave between worlds it was what it missed.
abstract final class RoundLight {
  static const _around = 72, _most = 5;
  static final _at = Float32List(_most * _around * 2);
  static final _tint = Int32List(_most * _around);
  static final _ways = Float32List.fromList([
    for (var i = 0; i < _around; i++) ...[
      math.cos(i * 2 * math.pi / _around),
      math.sin(i * 2 * math.pi / _around),
    ],
  ]);
  static final _order = () {
    final order = Uint16List((_most - 1) * _around * 6);
    var k = 0;
    for (var ring = 0; ring < _most - 1; ring++) {
      for (var i = 0; i < _around; i++) {
        final a = ring * _around + i, b = ring * _around + (i + 1) % _around;
        for (final p in [a, b, a + _around, b, b + _around, a + _around]) {
          order[k++] = p;
        }
      }
    }
    return order;
  }();
  static final _over = Paint(), _add = Paint()..blendMode = BlendMode.plus;

  /// Around [middle], of [color] (its own strength aside): [rings] from
  /// within to without, each how far out and how strong (0..1). Added to
  /// what's under it with [plus].
  static void draw(
    Canvas canvas,
    Offset middle,
    Color color,
    List<(double, double)> rings, {
    bool plus = false,
  }) {
    assert(rings.length > 1 && rings.length <= _most);
    final rgb = rgbOf(color);
    for (final (ring, (out, strong)) in rings.indexed) {
      var k = ring * _around * 2;
      for (var i = 0; i < _around * 2; i += 2) {
        _at[k++] = middle.dx + _ways[i] * out;
        _at[k++] = middle.dy + _ways[i + 1] * out;
      }
      final argb = ((strong.clamp(0.0, 1.0) * 255).round() << 24) | rgb;
      _tint.fillRange(ring * _around, (ring + 1) * _around, argb);
    }
    final points = rings.length * _around;
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_at, 0, points * 2),
      colors: Int32List.sublistView(_tint, 0, points),
      indices: Uint16List.sublistView(
        _order,
        0,
        (rings.length - 1) * _around * 6,
      ),
    );
    canvas.drawVertices(mesh, BlendMode.dst, plus ? _add : _over);
    mesh.dispose();
  }
}
