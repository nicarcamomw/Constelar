import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/logic/body_tone.dart';
import '../../../domain/logic/eclipses.dart';
import 'body_fade.dart';

/// Tsuki or Sunny on the day of a real eclipse, and, any other day, for a
/// moment when held: neither moves, only how it looks changes.
///
/// - The Sun: the Moon's dark disc over it, where it is: whole with the
///   pearl corona around it (total), a ring of fire (annular), or a bite
///   off its edge (partial). Its light turns to silver in a total one.
/// - The Moon: she turns copper red in the Earth's shadow (lunar), deeper
///   the more of her it covers.
///
/// Held for a moment (the secret), the total eclipse fades in over a second
/// and a half, stays a few seconds and fades out; on a real eclipse's day
/// the real one stays all day instead. With reduced motion it comes and
/// goes at once.
///
/// What it costs: the Sun's disc and corona are their own layer, drawn
/// again only while they fade in or out (a few circles and one path); the
/// Moon's red is her hour's tone, the same numbers her shader always takes.
/// Nothing at all on a day without an eclipse.
class EclipseBody extends StatefulWidget {
  const EclipseBody({
    super.key,
    required this.solar,
    required this.size,
    required this.now,
    required this.tone,
    required this.builder,
  });

  /// The Sun (Sunny) or the Moon (Tsuki).
  final bool solar;

  /// The body's diameter.
  final double size;

  /// The phone's time: the day an eclipse is looked for.
  final DateTime now;

  /// The hour's tone, what the body wears without an eclipse.
  final BodyTone tone;

  /// The body, in [tone] (the hour's, or the eclipse's over it).
  final Widget Function(BuildContext context, BodyTone tone) builder;

  /// How long the secret eclipse takes to come, and to go.
  static const fade = Duration(milliseconds: 1600);

  /// How long it stays.
  static const stay = Duration(seconds: 5);

  @override
  State<EclipseBody> createState() => _EclipseBodyState();
}

class _EclipseBodyState extends State<EclipseBody>
    with SingleTickerProviderStateMixin {
  late final _secret = AnimationController(
    vsync: this,
    duration: EclipseBody.fade,
  );
  late final _shown = CurvedAnimation(
    parent: _secret,
    curve: Curves.easeInOutSine,
  );
  Timer? _leave;

  /// Today's eclipse of this body, looked up once a day: the Sun's by its
  /// day, the Moon's by her night (noon to noon), as the greeting says it.
  Eclipse? _real;
  DateTime? _day;

  Eclipse? get _today {
    final now = widget.now.toLocal();
    final day = DateTime(
      now.year,
      now.month,
      now.day,
      widget.solar || now.hour < 12 ? 0 : 12,
    );
    if (day != _day) {
      _day = day;
      if (widget.solar) {
        final e = eclipseOn(now);
        _real = e != null && e.kind.solar ? e : null;
      } else {
        _real = lunarEclipseTonight(now);
      }
    }
    return _real;
  }

  void _hold() {
    if (_secret.isAnimating || _secret.value > 0) return;
    HapticFeedback.mediumImpact();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _secret.value = 1;
    } else {
      _secret.forward();
    }
    _leave?.cancel();
    _leave = Timer(
      EclipseBody.stay + (still ? Duration.zero : EclipseBody.fade),
      () {
        if (!mounted) return;
        if (MediaQuery.disableAnimationsOf(context)) {
          _secret.value = 0;
        } else {
          _secret.reverse();
        }
      },
    );
  }

  @override
  void dispose() {
    _leave?.cancel();
    _shown.dispose();
    _secret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final real = _today;
    final total = widget.solar
        ? EclipseKind.solarTotal
        : EclipseKind.lunarTotal;
    // One shape whatever the day: the body below is never made anew (its
    // turning, its stream) when an eclipse comes or goes.
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        // Rebuilt only while the secret fades: at rest, nothing is.
        AnimatedBuilder(
          animation: _shown,
          builder: (context, _) => real != null
              ? _look(context, real.kind, real.magnitude, 1)
              : _look(context, total, 1, _shown.value),
        ),
        // Held on the body itself (around it, the sky keeps its own hold).
        // A real eclipse stays all day: nothing to hold for.
        if (real == null)
          SizedBox.square(
            dimension: widget.size,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onLongPress: _hold,
            ),
          ),
      ],
    );
  }

  /// The body in [kind] at [amount] (0 none, 1 all of it).
  Widget _look(
    BuildContext context,
    EclipseKind kind,
    double magnitude,
    double amount,
  ) {
    final tone = amount <= 0
        ? widget.tone
        : BodyTone.lerp(
            widget.tone,
            _toneOf(kind, magnitude, widget.tone),
            amount,
          );
    BodyFade.of(context)?.covered = kind.solar && amount > 0;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        widget.builder(context, tone),
        if (kind.solar && amount > 0)
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size.square(widget.size * 2.2),
                painter: _MoonShadow(kind, magnitude, amount),
              ),
            ),
          ),
      ],
    );
  }

  /// What the body wears in [kind]: the Sun's light silver in a total
  /// eclipse (its corona) and deeper fire in an annular one; the Moon copper
  /// red, as much as the shadow covers her.
  static BodyTone _toneOf(EclipseKind kind, double magnitude, BodyTone hour) =>
      switch (kind) {
        EclipseKind.solarTotal => const BodyTone(0.9, 0.95, 1.06, 0.6),
        EclipseKind.solarAnnular => const BodyTone(1.12, 0.74, 0.5),
        EclipseKind.solarPartial => hour,
        EclipseKind.lunarTotal => _blood,
        EclipseKind.lunarPartial => BodyTone.lerp(
          hour,
          _blood,
          0.35 + 0.4 * magnitude,
        ),
      };

  static const _blood = BodyTone(0.98, 0.4, 0.27, 0.25);
}

/// The Moon in front of the Sun, at the Sun's place: its dark disc and, in a
/// total eclipse, the corona around it.
class _MoonShadow extends CustomPainter {
  _MoonShadow(this.kind, this.magnitude, this.amount);

  final EclipseKind kind;
  final double magnitude, amount;

  /// The corona's streamers, for a Sun of radius 1: made once.
  static final _streamers = () {
    final rnd = math.Random(29);
    final path = Path();
    const count = 14;
    for (var i = 0; i < count; i++) {
      final a = math.pi * 2 * (i + rnd.nextDouble() * 0.6) / count;
      // Longer toward the Sun's equator, as the real corona.
      final len =
          1.35 + 0.55 * math.pow(math.cos(a).abs(), 2) * rnd.nextDouble();
      final half = 0.05 + rnd.nextDouble() * 0.05;
      path
        ..moveTo(math.cos(a - half), math.sin(a - half))
        ..quadraticBezierTo(
          math.cos(a) * (1 + len) / 2,
          math.sin(a) * (1 + len) / 2,
          math.cos(a) * len,
          math.sin(a) * len,
        )
        ..quadraticBezierTo(
          math.cos(a) * (1 + len) / 2,
          math.sin(a) * (1 + len) / 2,
          math.cos(a + half),
          math.sin(a + half),
        )
        ..close();
    }
    return path;
  }();

  static const _night = Color(0xFF05060A);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    // The Sun's radius (its box is 2.2 times its width).
    final r = size.width / 2.2 / 2;
    final a = amount.clamp(0.0, 1.0);
    switch (kind) {
      case EclipseKind.solarTotal:
        // The corona: a pearl glow and its streamers.
        final corona = r * 2.3;
        canvas.drawCircle(
          c,
          corona,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.radial(
              c,
              corona,
              [
                const Color(0xFFFFFFFF).withValues(alpha: 0.5 * a),
                const Color(0xFFDDE8FF).withValues(alpha: 0.16 * a),
                const Color(0x00DDE8FF),
              ],
              const [0.42, 0.6, 1],
            ),
        );
        canvas
          ..save()
          ..translate(c.dx, c.dy)
          ..scale(r)
          ..drawPath(
            _streamers,
            Paint()
              ..blendMode = BlendMode.plus
              ..shader = ui.Gradient.radial(
                Offset.zero,
                1.9,
                [
                  const Color(0xFFF4F7FF).withValues(alpha: 0.3 * a),
                  const Color(0xFFDDE8FF).withValues(alpha: 0),
                ],
                const [0.5, 1],
              ),
          )
          ..restore();
        _disc(canvas, c, r * 1.015, a);
        // The chromosphere: a thin pink rim just showing.
        canvas.drawCircle(
          c,
          r * 1.015,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..blendMode = BlendMode.plus
            ..color = const Color(0xFFFF7A9A).withValues(alpha: 0.4 * a),
        );
      case EclipseKind.solarAnnular:
        // Smaller than the Sun: its rim burns all round.
        _disc(canvas, c, r * 0.9, a);
      case EclipseKind.solarPartial:
        // A bite off its upper right, as much as is covered; nothing past
        // the Sun's edge (the Moon can't be seen against the sky).
        final towards = Offset.fromDirection(-math.pi / 4);
        canvas
          ..save()
          ..clipPath(
            Path()..addOval(Rect.fromCircle(center: c, radius: r * 1.01)),
          );
        _disc(canvas, c + towards * (2 * r * (1 - magnitude)), r * 1.01, a);
        canvas.restore();
      case EclipseKind.lunarTotal || EclipseKind.lunarPartial:
        break;
    }
  }

  /// The Moon's night side: nearly black, a breath lighter in the middle
  /// (earthshine).
  static void _disc(Canvas canvas, Offset c, double radius, double a) {
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          c - Offset(radius * 0.2, radius * 0.2),
          radius * 1.2,
          [
            const Color(0xFF151A24).withValues(alpha: a),
            _night.withValues(alpha: a),
          ],
        ),
    );
  }

  @override
  bool shouldRepaint(_MoonShadow old) =>
      old.kind != kind || old.magnitude != magnitude || old.amount != amount;
}
