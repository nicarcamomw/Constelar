import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tokens.dart';

/// A 1..5 rating you tap, or hold and slide across: the icons light up
/// under the finger one after another, the one you're on lifts, and the
/// note is kept when you let go. Sliding back past the first clears it;
/// tapping the current note clears it too.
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

  final int? value;
  final ValueChanged<int?> onChanged;
  final IconData lit;
  final IconData off;
  final Color color;
  final Color offColor;

  /// What a reader says for each icon (1..5).
  final String Function(int) label;
  final double size;
  final double gap;

  /// How far (in turns) an icon turns as it lights: a sun's rays spin in.
  final double spin;

  @override
  State<GlideRating> createState() => _GlideRatingState();
}

class _GlideRatingState extends State<GlideRating> {
  /// The note under the finger while it's down; null when it isn't.
  int? _held;

  double get _slot => widget.size + widget.gap;

  int _at(double dx) {
    if (dx < widget.gap) return 0;
    return (dx / _slot).ceil().clamp(0, 5);
  }

  void _start(Offset p) {
    final i = _at(p.dx);
    HapticFeedback.selectionClick();
    setState(() => _held = i);
  }

  void _move(Offset p) {
    final i = _at(p.dx);
    if (i == _held) return;
    HapticFeedback.selectionClick();
    setState(() => _held = i);
  }

  void _end() {
    final i = _held;
    if (i == null) return;
    setState(() => _held = null);
    final next = i == 0 ? null : i;
    if (next != widget.value) {
      HapticFeedback.lightImpact();
      widget.onChanged(next);
    }
  }

  void _tap(int i) {
    HapticFeedback.selectionClick();
    widget.onChanged(widget.value == i ? null : i);
  }

  @override
  Widget build(BuildContext context) {
    final down = _held != null;
    final shown = _held ?? widget.value ?? 0;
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Semantics(
              button: true,
              selected: i <= (widget.value ?? 0),
              label: widget.label(i),
              excludeSemantics: true,
              onTap: () => _tap(i),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: widget.gap / 2),
                child: _Glyph(
                  lit: i <= shown,
                  focus: down && i == shown,
                  lifted: down,
                  // The light runs along: each one a little after the last.
                  delay: i,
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
    );
  }
}

class _Glyph extends StatelessWidget {
  const _Glyph({
    required this.lit,
    required this.focus,
    required this.lifted,
    required this.delay,
    required this.size,
    required this.litIcon,
    required this.offIcon,
    required this.color,
    required this.offColor,
    required this.spin,
  });

  final bool lit;
  final bool focus;
  final bool lifted;
  final int delay;
  final double size;
  final IconData litIcon;
  final IconData offIcon;
  final Color color;
  final Color offColor;
  final double spin;

  @override
  Widget build(BuildContext context) {
    final duration = Duration(milliseconds: 180 + 45 * delay);
    final scale = focus
        ? 1.38
        : lit
        ? (lifted ? 1.16 : 1.08)
        : (lifted ? 0.92 : 1.0);
    return AnimatedSlide(
      offset: Offset(0, focus ? -0.12 : 0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: AnimatedScale(
        scale: scale,
        duration: duration,
        curve: Curves.easeOutBack,
        child: AnimatedRotation(
          turns: lit ? spin : 0,
          duration: duration,
          curve: Curves.easeOutCubic,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: lit ? (focus ? 1.4 : 1) : 0),
            duration: duration,
            curve: Curves.easeOut,
            builder: (context, glow, _) {
              final on = glow.clamp(0.0, 1.0);
              return Icon(
                on > 0.5 ? litIcon : offIcon,
                size: size,
                color: Color.lerp(offColor, color, on),
                shadows: glow > 0
                    ? [
                        Shadow(
                          color: color.withValues(alpha: 0.55 * on),
                          blurRadius: size * 0.55 * glow,
                        ),
                      ]
                    : null,
              );
            },
          ),
        ),
      ),
    );
  }
}
