import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../state/ambiente_providers.dart';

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

  /// True for the one frame of a change that's hidden whole (see
  /// CelestialSwap): the light is drawn on it, so that the GPU has done it
  /// once by the time it's seen.
  static final makingReady = ValueNotifier(false);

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

class _FlashPainter extends CustomPainter {
  _FlashPainter(this.t, this.color, this.radius)
    : super(repaint: Listenable.merge([t, ArrivalFlash.makingReady]));

  final Animation<double> t;
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final v = ArrivalFlash.makingReady.value ? 0.3 : t.value;
    if (v <= 0 || v >= 1) return;
    final c = size.center(Offset.zero);
    // Swells fast, fades slow.
    final glow = math.pow(math.sin(math.pi * math.pow(v, 0.6)), 1.4).toDouble();
    final r = radius * (1.1 + 1.3 * Curves.easeOut.transform(v));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(
          c,
          r,
          [
            color.withValues(alpha: 0.42 * glow),
            color.withValues(alpha: 0.16 * glow),
            color.withValues(alpha: 0),
          ],
          const [0.35, 0.65, 1],
        ),
    );
    // A thin ring running out, gone as it slows: left to fade on its own
    // time it hung still over what's written below.
    final out = Curves.easeOutCubic.transform(v);
    canvas.drawCircle(
      c,
      radius * (1.05 + 1.2 * out),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..blendMode = BlendMode.plus
        ..color = color.withValues(alpha: 0.5 * (1 - out)),
    );
  }

  @override
  bool shouldRepaint(_FlashPainter old) =>
      old.t != t || old.color != color || old.radius != radius;
}
