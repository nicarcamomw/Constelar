import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tokens.dart';

/// A 0.5..5 rating, in halves, you tap (the left half of an icon is its
/// half) or hold and slide across. Nothing in it jumps:
///
/// - each icon lights on a spring of its own, one a beat after the other,
///   so the light runs along from where the finger is, filling each icon
///   from its left (half of one for a half); it swells a little past its
///   size and settles (and a sun's rays turn in);
/// - while held, a soft lift follows the finger continuously, not icon by
///   icon: the one under it rises most, its neighbours a little;
/// - letting go keeps the note with a small burst of sparks from every lit
///   icon, and everything sinks back into place.
///
/// Sliding back past the first clears it; tapping the current note clears
/// it too. With reduced motion it changes at once.
class GlideRating extends StatefulWidget {
  const GlideRating({
    super.key,
    required this.value,
    required this.onChanged,
    required this.lit,
    required this.off,
    required this.color,
    required this.label,
    this.offColor = AppColors.lunaFaint,
    this.size = 26,
    this.gap = 6,
    this.spin = 0,
  });

  final double? value;
  final ValueChanged<double?> onChanged;
  final IconData lit;
  final IconData off;
  final Color color;
  final Color offColor;

  /// What a reader says for a note (0.5..5).
  final String Function(double) label;
  final double size;
  final double gap;

  /// How far (in turns) an icon turns as it lights: a sun's rays spin in.
  final double spin;

  @override
  State<GlideRating> createState() => _GlideRatingState();
}

class _GlideRatingState extends State<GlideRating>
    with TickerProviderStateMixin {
  /// How lit each icon is: 0 off, 0.5 half, 1 lit (a little past it on
  /// the way).
  late final _light = List.generate(
    5,
    (i) => AnimationController.unbounded(
      vsync: this,
      value: _part(widget.value ?? 0, i),
    ),
  );

  /// How much of each icon the note lights once the springs rest: what its
  /// light is measured against (a half warms its left half all the way).
  /// Each icon's change: from how lit it was to how lit it'll be.
  late final _want = List.generate(5, (i) {
    final p = _part(widget.value ?? 0, i);
    return ValueNotifier((from: p, to: p));
  });

  /// How much of icon [i] a note of [n] lights.
  static double _part(double n, int i) => (n - i).clamp(0.0, 1.0);

  /// Where the finger is, in icons (1 = over the first), smoothed.
  late final _cursor = AnimationController.unbounded(vsync: this);

  /// 1 while the finger is down, springing back to 0 after.
  late final _lift = AnimationController.unbounded(vsync: this);

  /// The sparks of a note kept, 0..1.
  late final _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  final _pending = List<Timer?>.filled(5, null);

  /// The note under the finger while it's down; null when it isn't.
  double? _held;

  /// The last note this gave its parent: when it comes back as [value], the
  /// light is already running there and isn't started over.
  double? _sent;
  var _hasSent = false;

  void _send(double? next) {
    _sent = next;
    _hasSent = true;
    widget.onChanged(next);
  }

  static const _bouncy = SpringDescription(
    mass: 1,
    stiffness: 420,
    damping: 15,
  );
  static const _firm = SpringDescription(mass: 1, stiffness: 900, damping: 52);

  bool get _still => MediaQuery.disableAnimationsOf(context);

  double get _slot => widget.size + widget.gap;

  /// The note at [dx]: an icon's left edge is its half, from a little
  /// before its middle on the whole of it (a tap on its middle is all of
  /// it); before the first, none.
  double _at(double dx) {
    if (dx < widget.gap / 2) return 0;
    final at = dx / _slot;
    final i = at.floor();
    return (i + (at - i < 0.42 ? 0.5 : 1.0)).clamp(0.5, 5.0);
  }

  void _spring(
    AnimationController c,
    double to, [
    SpringDescription s = _bouncy,
  ]) {
    if (_still) {
      c.value = to;
      return;
    }
    c.animateWith(SpringSimulation(s, c.value, to, c.velocity));
  }

  /// Lights a note of [n], each icon a beat after the last, starting from
  /// [from] (the note under the finger, or where the old one ended).
  void _show(double n, {double? from}) {
    final origin = (from ?? n).ceil();
    for (var i = 0; i < 5; i++) {
      final want = _part(n, i);
      _pending[i]?.cancel();
      final c = _light[i];
      _want[i].value = (from: c.value.clamp(0.0, 1.0), to: want);
      if ((c.value - want).abs() < 0.01 && !c.isAnimating) continue;
      final beat = (origin - 1 - i).abs();
      if (beat == 0 || _still) {
        _spring(c, want);
      } else {
        _pending[i] = Timer(
          Duration(milliseconds: 34 * beat),
          () => _spring(c, want),
        );
      }
    }
  }

  void _follow(Offset p) {
    final at = (p.dx / _slot + 0.5).clamp(0.5, 5.5);
    _spring(_cursor, at, _firm);
  }

  void _start(Offset p) {
    final i = _at(p.dx);
    HapticFeedback.selectionClick();
    _cursor.value = (p.dx / _slot + 0.5).clamp(0.5, 5.5);
    _spring(_lift, 1, _firm);
    _held = i;
    _show(i, from: math.max(i, 0.5));
  }

  void _move(Offset p) {
    _follow(p);
    final i = _at(p.dx);
    if (i == _held) return;
    HapticFeedback.selectionClick();
    _held = i;
    _show(i, from: math.max(i, 0.5));
  }

  void _end() {
    final i = _held;
    if (i == null) return;
    _held = null;
    _spring(_lift, 0);
    final next = i == 0 ? null : i;
    if (next != null && !_still) _burst.forward(from: 0);
    if (next != widget.value) {
      HapticFeedback.lightImpact();
      _send(next);
    }
  }

  /// A tap on [i]: that note, or none if it was it already.
  void _tap(double i) => _set(widget.value == i ? null : i, from: i);

  void _set(double? next, {double? from}) {
    HapticFeedback.selectionClick();
    _show(next ?? 0, from: from ?? next ?? 0.5);
    if (next != null && !_still) _burst.forward(from: 0);
    _send(next);
  }

  @override
  void didUpdateWidget(GlideRating old) {
    super.didUpdateWidget(old);
    // A note set from elsewhere (or undone): run the light there.
    if (old.value == widget.value) return;
    if (_hasSent && widget.value == _sent) {
      _hasSent = false;
      return;
    }
    _hasSent = false;
    if (_held == null) _show(widget.value ?? 0, from: old.value ?? 0.5);
  }

  @override
  void dispose() {
    for (final t in _pending) {
      t?.cancel();
    }
    for (final c in _light) {
      c.dispose();
    }
    for (final w in _want) {
      w.dispose();
    }
    _cursor.dispose();
    _lift.dispose();
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.value ?? 0;
    return Semantics(
      slider: true,
      value: widget.label(v),
      increasedValue: widget.label(math.min(5, v + 0.5)),
      decreasedValue: widget.label(math.max(0, v - 0.5)),
      onIncrease: v >= 5 ? null : () => _set(math.min(5, v + 0.5)),
      onDecrease: v <= 0 ? null : () => _set(v <= 0.5 ? null : v - 0.5),
      child: _gestures(context),
    );
  }

  Widget _gestures(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) {
        final i = _at(d.localPosition.dx);
        if (i > 0) _tap(i);
      },
      onHorizontalDragStart: (d) => _start(d.localPosition),
      onHorizontalDragUpdate: (d) => _move(d.localPosition),
      onHorizontalDragEnd: (_) => _end(),
      onHorizontalDragCancel: _end,
      onLongPressStart: (d) => _start(d.localPosition),
      onLongPressMoveUpdate: (d) => _move(d.localPosition),
      onLongPressEnd: (_) => _end(),
      onLongPressCancel: _end,
      child: CustomPaint(
        foregroundPainter: _Sparks(
          burst: _burst,
          light: _light,
          slot: _slot,
          size: widget.size,
          color: widget.color,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              Semantics(
                button: true,
                selected: i <= (widget.value ?? 0),
                label: widget.label(i.toDouble()),
                excludeSemantics: true,
                onTap: () => _tap(i.toDouble()),
                child: Padding(
                  // As tall as a finger, however small the icons.
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.gap / 2,
                    vertical: math.max(0, (44 - widget.size) / 2),
                  ),
                  child: _Glyph(
                    index: i,
                    light: _light[i - 1],
                    want: _want[i - 1],
                    cursor: _cursor,
                    lift: _lift,
                    size: widget.size,
                    litIcon: widget.lit,
                    offIcon: widget.off,
                    color: widget.color,
                    offColor: widget.offColor,
                    spin: widget.spin,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One icon: rebuilt only while its own springs (or the finger's lift)
/// move, and then only its transforms and colors.
///
/// Lighting, it warms rather than wipes: the dim outline gives way to the
/// filled icon, which goes from the dim color through its own to a flash
/// near white at the spring's peak, and settles in its color with a glow.
/// Going out, the same backwards. A half warms its left half.
class _Glyph extends StatelessWidget {
  const _Glyph({
    required this.index,
    required this.light,
    required this.want,
    required this.cursor,
    required this.lift,
    required this.size,
    required this.litIcon,
    required this.offIcon,
    required this.color,
    required this.offColor,
    required this.spin,
  });

  final int index;
  final Animation<double> light, cursor, lift;
  final ValueListenable<({double from, double to})> want;
  final double size;
  final IconData litIcon;
  final IconData offIcon;
  final Color color;
  final Color offColor;
  final double spin;

  /// The flash at the peak: the color, nearly white.
  Color get _flash => Color.lerp(color, Colors.white, 0.7)!;

  @override
  Widget build(BuildContext context) {
    final off = Icon(offIcon, size: size, color: offColor);
    return AnimatedBuilder(
      animation: Listenable.merge([light, want, cursor, lift]),
      builder: (context, _) {
        final l = light.value;
        final (:from, to: w) = want.value;
        final on = l.clamp(0.0, 1.0);
        final held = lift.value.clamp(0.0, 1.2);
        // How close the finger is to this one, 0..1, while held.
        final near = math.max(0.0, 1 - (cursor.value - index).abs()) * held;
        final scale = 1 + 0.1 * l + 0.32 * near - 0.06 * held * (1 - on);
        // A sun's rays are done turning at half lit: a half shows still.
        final turn = spin * 2 * math.pi * math.min(1.0, l * 2);
        // What part of it shows lit, and how warm that part is (past 1 at
        // the spring's peak, a flash). Lighting: the part it'll keep,
        // warming. Going down: the light shrinks back to what stays.
        // Going out: the part it had, cooling.
        final double part;
        final double heat;
        if (w >= from && w > 0) {
          part = w;
          heat = (l / w).clamp(0.0, 1.35);
        } else if (w > 0) {
          part = on.clamp(w, 1.0);
          heat = l >= w ? 1 : l / w;
        } else {
          part = from > 0.5 ? 1 : 0.5;
          heat = from > 0 ? (l / from).clamp(0.0, 1.0) : 0;
        }
        final warm = Curves.easeOut.transform(heat.clamp(0.0, 1.0));
        final glowing = heat > 1
            ? Color.lerp(color, _flash, ((heat - 1) / 0.35).clamp(0.0, 1.0))!
            : Color.lerp(offColor, color, warm)!;
        return Transform.translate(
          offset: Offset(0, -size * 0.16 * near),
          child: Transform.scale(
            scale: scale,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // The outline, where it isn't lit; under the lit part it
                // fades as that warms (a filled icon's edge isn't the
                // outline's, and it would show through).
                ClipRect(
                  clipper: _Part(part, right: true),
                  child: Transform.rotate(angle: turn, child: off),
                ),
                if (heat < 1)
                  ClipRect(
                    clipper: _Part(part),
                    child: Opacity(
                      opacity: 1 - heat.clamp(0.0, 1.0),
                      child: Transform.rotate(angle: turn, child: off),
                    ),
                  ),
                if (heat > 0.01)
                  // Its lit part: half of it for a half.
                  ClipRect(
                    clipper: _Part(part),
                    child: Transform.rotate(
                      angle: turn,
                      child: Icon(
                        litIcon,
                        size: size,
                        // The filled icon comes in over the outline.
                        color: glowing.withValues(
                          alpha: glowing.a * math.min(1.0, heat * 1.6),
                        ),
                        // Its glow keeps its shape (a moon's isn't a disc).
                        shadows: [
                          Shadow(
                            color: color.withValues(
                              alpha:
                                  (0.5 * warm +
                                          0.3 * near +
                                          0.4 * (heat - 1).clamp(0.0, 0.35))
                                      .clamp(0.0, 1.0),
                            ),
                            blurRadius: size * (0.35 + 0.25 * near),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The left [part] (0..1) of a box, or what's right of it; a side taken
/// whole reaches past the box, so a glow isn't cut.
class _Part extends CustomClipper<Rect> {
  const _Part(this.part, {this.right = false});
  final double part;
  final bool right;

  @override
  Rect getClip(Size size) {
    final x = size.width * part.clamp(0.0, 1.0);
    final far = part >= 1 ? size.width * 2 : x;
    final near = part <= 0 ? -size.width : x;
    return right
        ? Rect.fromLTRB(near, -size.height, size.width * 2, size.height * 2)
        : Rect.fromLTRB(-size.width, -size.height, far, size.height * 2);
  }

  @override
  bool shouldReclip(_Part old) => old.part != part || old.right != right;
}

/// Sparks thrown off every lit icon when a note is kept.
class _Sparks extends CustomPainter {
  _Sparks({
    required this.burst,
    required this.light,
    required this.slot,
    required this.size,
    required this.color,
  }) : super(repaint: burst);

  final Animation<double> burst;
  final List<Animation<double>> light;
  final double slot, size;
  final Color color;

  static final _paint = Paint();

  @override
  void paint(Canvas canvas, Size box) {
    final b = burst.value;
    if (b == 0 || b == 1) return;
    final out = Curves.easeOutCubic.transform(b);
    final fade = math.pow(1 - b, 1.5).toDouble();
    final cy = box.height / 2;
    for (var i = 0; i < light.length; i++) {
      final on = light[i].value.clamp(0.0, 1.0);
      if (on < 0.5) continue;
      final c = Offset(slot * i + slot / 2, cy);
      for (var k = 0; k < 6; k++) {
        final a = (k / 6 + i * 0.13) * math.pi * 2;
        final dist = size * (0.45 + 0.5 * out);
        final p = c + Offset(math.cos(a), math.sin(a)) * dist;
        _paint.color = (k.isEven ? color : Colors.white).withValues(
          alpha: 0.85 * fade * on,
        );
        canvas.drawCircle(p, 1.6 * (1 - 0.5 * b), _paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Sparks old) =>
      old.burst != burst ||
      old.slot != slot ||
      old.size != size ||
      old.color != color;
}
