import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../sky/home_body.dart';

/// The moon and the sun on one wheel, turning about a point far below
/// them: as the ambiente changes it turns, the one there goes down and out
/// to its side and the other rises in from the opposite one. To Sunny the
/// moon leaves by the left and the sun comes from the right (where each
/// half of the switch is); back to Tsuki, the other way. A faint arc of
/// light, the wheel's rim, shows its path while it turns.
///
/// Only at a change, only where it's seen (not in a tab out of sight), and
/// never with reduced motion: then the body is simply the other one. The
/// body leaving keeps its state, so nothing it holds starts over.
class CelestialSwap extends StatefulWidget {
  const CelestialSwap({
    super.key,
    required this.ambiente,
    required this.tsuki,
    required this.sunny,
  });

  final Ambiente ambiente;
  final Widget tsuki;
  final Widget sunny;

  /// How long the wheel takes to turn: about as long as the new sky takes
  /// to open behind it.
  static const duration = Duration(milliseconds: 1050);

  @override
  State<CelestialSwap> createState() => _CelestialSwapState();
}

class _CelestialSwapState extends State<CelestialSwap>
    with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(
    vsync: this,
    duration: CelestialSwap.duration,
    value: 1,
  );

  /// The body going out while the wheel turns; null at rest.
  Ambiente? _leaving;

  /// How far apart the two sit on the wheel, in radians.
  static const _apart = 0.8;

  /// The wheel's radius, from its hub far below to a body's center.
  static const _reach = HomeBody.size * 2.3;

  /// A dial turning: slow off the mark, quick through the middle, and a
  /// touch past at the end before it settles.
  static const _curve = Cubic(0.48, 0, 0.18, 1.08);

  var _generation = 0;

  @override
  void didUpdateWidget(CelestialSwap old) {
    super.didUpdateWidget(old);
    if (old.ambiente == widget.ambiente) return;
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _turn.value = 1;
      _leaving = null;
      return;
    }
    _leaving = old.ambiente;
    _turn.value = 0;
    final gen = ++_generation;
    // The frame the ambiente changes is the heavy one: the wheel waits it
    // out and starts on the next, smooth from its first step (as the sky).
    SchedulerBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance.scheduleFrameCallback((_) {
        if (!mounted || gen != _generation) return;
        _turn.forward(from: 0).whenCompleteOrCancel(() {
          if (mounted && gen == _generation) setState(() => _leaving = null);
        });
      });
    });
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  Widget _body(Ambiente a) => a == Ambiente.sunny ? widget.sunny : widget.tsuki;

  @override
  Widget build(BuildContext context) {
    final leaving = _leaving;
    final current = widget.ambiente;
    // To Sunny the wheel turns left (counterclockwise); to Tsuki, right.
    final sign = current == Ambiente.sunny ? 1.0 : -1.0;

    // Keyed by body, the same shape coming or going: the one leaving is the
    // same element it was, nothing in it starts over.
    Widget onWheel(Ambiente a, {required bool arriving}) => KeyedSubtree(
      key: ValueKey(a),
      // Going out, it takes no touches on its way.
      child: IgnorePointer(
        ignoring: !arriving,
        child: AnimatedBuilder(
          animation: _turn,
          child: RepaintBoundary(child: _body(a)),
          builder: (context, child) {
            final t = _curve.transform(_turn.value);
            // Where it sits on the wheel: 0 at the top, ±_apart out of sight.
            final angle = arriving
                ? sign * _apart * (1 - t)
                : -sign * _apart * t.clamp(0.0, 1.0);
            final off = (angle.abs() / _apart).clamp(0.0, 1.0);
            // Smaller and dimmer as it goes down the wheel: it goes behind.
            final scale = 1 - 0.22 * off;
            final opacity = (1 - math.pow(off, 2.2)).clamp(0.0, 1.0).toDouble();
            return Opacity(
              opacity: opacity,
              child: Transform.rotate(
                angle: angle,
                origin: const Offset(0, _reach),
                child: Transform.scale(scale: scale, child: child),
              ),
            );
          },
        ),
      ),
    );

    final turning = leaving != null;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (turning)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _Rim(
                  _turn,
                  from: leaving == Ambiente.sunny
                      ? SunnyColors.sol
                      : AppColors.seron,
                  to: current == Ambiente.sunny
                      ? SunnyColors.sol
                      : AppColors.seron,
                  sign: sign,
                  reach: _reach,
                  apart: _apart,
                ),
              ),
            ),
          ),
        // Going out, under the one arriving.
        if (turning) onWheel(leaving, arriving: false),
        onWheel(current, arriving: true),
      ],
    );
  }
}

/// The wheel's rim while it turns: a thin arc through both bodies' path,
/// from the light leaving to the light arriving, there only mid-turn.
class _Rim extends CustomPainter {
  _Rim(
    this.t, {
    required this.from,
    required this.to,
    required this.sign,
    required this.reach,
    required this.apart,
  }) : super(repaint: t);

  final Animation<double> t;
  final Color from, to;
  final double sign, reach, apart;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v <= 0 || v >= 1) return;
    final shown = math.pow(math.sin(v * math.pi), 1.5).toDouble();
    final hub = size.center(Offset.zero) + Offset(0, reach);
    final rect = Rect.fromCircle(center: hub, radius: reach);
    // Straight up from the hub, swept both ways as far as the bodies go.
    const up = -math.pi / 2;
    final start = up - apart * 1.15;
    final sweep = apart * 2.3;
    // The leaving light on the side it goes to, the arriving one where it
    // comes from.
    final a = sign > 0 ? from : to, b = sign > 0 ? to : from;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.sweep(
        hub,
        [
          a.withValues(alpha: 0),
          a.withValues(alpha: 0.75 * shown),
          Color.lerp(a, b, 0.5)!.withValues(alpha: 0.55 * shown),
          b.withValues(alpha: 0.75 * shown),
          b.withValues(alpha: 0),
        ],
        const [0, 0.2, 0.5, 0.8, 1],
        TileMode.clamp,
        start,
        start + sweep,
      );
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      paint
        ..strokeWidth = 6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      paint
        ..strokeWidth = 1.2
        ..maskFilter = null,
    );
  }

  @override
  bool shouldRepaint(_Rim old) =>
      old.t != t ||
      old.from != from ||
      old.to != to ||
      old.sign != sign ||
      old.reach != reach;
}
