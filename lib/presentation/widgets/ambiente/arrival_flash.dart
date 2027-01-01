import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../state/ambiente_providers.dart';
import '../sky/glow_batch.dart';

/// The moon or the sun arriving with the new ambiente: as the new sky
/// finishes opening, a soft burst of its light swells from behind it and a
/// thin ring runs out. Only right after a switch (not on opening the app),
/// once, and then it costs nothing.
class ArrivalFlash extends StatefulWidget {
  const ArrivalFlash({
    super.key,
    required this.color,
    required this.radius,
    required this.child,
  });

  final Color color;

  /// The body's radius.
  final double radius;
  final Widget child;

  @override
  State<ArrivalFlash> createState() => _ArrivalFlashState();
}

class _ArrivalFlashState extends State<ArrivalFlash>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  /// Lands as the wave (~1 s) is nearly open.
  static const _at = Duration(milliseconds: 620);

  /// The body is built long before it arrives and waits out of sight, its
  /// motion off: it arrives as that comes on, not as it's built. Heard
  /// without depending on it, so nothing is rebuilt.
  ValueListenable<TickerModeData>? _sight;
  Timer? _wait;

  /// The switch it already lit up for: once for each.
  DateTime? _seen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sight = TickerMode.getValuesNotifier(context);
    if (identical(sight, _sight)) return;
    _sight?.removeListener(_arrive);
    _sight = sight..addListener(_arrive);
    _arrive();
  }

  void _arrive() {
    if (!_sight!.value.enabled) {
      _wait?.cancel();
      return;
    }
    final switched = ambienteSwitchedAt;
    if (switched == null || switched == _seen) return;
    final since = DateTime.now().difference(switched);
    if (since > const Duration(milliseconds: 1500)) return;
    _seen = switched;
    final wait = _at - since;
    _wait?.cancel();
    _wait = Timer(wait.isNegative ? Duration.zero : wait, () {
      if (mounted && !MediaQuery.disableAnimationsOf(context)) {
        _c.forward(from: 0);
      }
    });
  }

  @override
  void dispose() {
    _sight?.removeListener(_arrive);
    _wait?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(
            painter: _FlashPainter(_c, widget.color, widget.radius),
          ),
        ),
      ),
      widget.child,
    ],
  );
}

/// A small mesh of rings from its edge out: it lands on the wave's fullest
/// frames, where a gradient made anew on each was what the phone missed.
class _FlashPainter extends CustomPainter {
  _FlashPainter(this.t, this.color, this.radius) : super(repaint: t);

  final Animation<double> t;
  final Color color;
  final double radius;

  static const _around = 72, _rings = 4;
  static final _at = Float32List(_rings * _around * 2);
  static final _tint = Int32List(_rings * _around);
  static final _order = () {
    final order = Uint16List((_rings - 1) * _around * 6);
    var k = 0;
    for (var ring = 0; ring < _rings - 1; ring++) {
      for (var i = 0; i < _around; i++) {
        final a = ring * _around + i, b = ring * _around + (i + 1) % _around;
        for (final p in [a, b, a + _around, b, b + _around, a + _around]) {
          order[k++] = p;
        }
      }
    }
    return order;
  }();
  static final _add = Paint()..blendMode = BlendMode.plus;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v <= 0 || v >= 1) return;
    final c = size.center(Offset.zero);
    // Swells fast, fades slow.
    final glow = math.pow(math.sin(math.pi * math.pow(v, 0.6)), 1.4).toDouble();
    // Its light from its own edge out, like a breath: no line of its own,
    // which hung over what's written below.
    final r = radius * (1.2 + 0.62 * Curves.easeOut.transform(v));
    final rgb = rgbOf(color);
    for (final (ring, (out, lit)) in [
      (radius * 0.8, 0.0),
      (radius, 0.62 * glow),
      (radius + (r - radius) * 0.4, 0.22 * glow),
      (r, 0.0),
    ].indexed) {
      for (var i = 0; i < _around; i++) {
        final a = i * 2 * math.pi / _around, k = (ring * _around + i) * 2;
        _at[k] = c.dx + math.cos(a) * out;
        _at[k + 1] = c.dy + math.sin(a) * out;
      }
      final argb = ((lit * 255).round() << 24) | rgb;
      _tint.fillRange(ring * _around, (ring + 1) * _around, argb);
    }
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      _at,
      colors: _tint,
      indices: _order,
    );
    canvas.drawVertices(mesh, BlendMode.dst, _add);
    mesh.dispose();
  }

  @override
  bool shouldRepaint(_FlashPainter old) =>
      old.t != t || old.color != color || old.radius != radius;
}
