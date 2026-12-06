import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../state/ambiente_providers.dart';
import '../sky/starfield.dart';

/// The shell's sky. When the ambiente changes, the new sky opens as a circle
/// from where the switch was touched, with a rim of its light, over the old
/// one. Once it has opened the old sky is removed and stops costing anything.
///
/// Each sky keeps its place in the tree by key, so the one that stays is
/// never rebuilt from scratch, and the circle is only re-clipped (not
/// rebuilt) while it grows. With reduced motion the change is instant.
class AmbientBackdrop extends StatefulWidget {
  const AmbientBackdrop({super.key});

  static const duration = Duration(milliseconds: 950);

  @override
  State<AmbientBackdrop> createState() => _AmbientBackdropState();
}

class _AmbientBackdropState extends State<AmbientBackdrop>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AmbientBackdrop.duration,
  );
  late final _reveal = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );
  Ambiente? _current;
  Ambiente? _leaving;
  Offset? _origin;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = AmbientScope.of(context);
    if (_current == null) {
      _current = next;
      return;
    }
    if (next == _current) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _current = next;
      _leaving = null;
      return;
    }
    _leaving = _current;
    _current = next;
    _origin = ambienteRevealOrigin.value;
    _controller.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted) setState(() => _leaving = null);
    });
  }

  @override
  void dispose() {
    _reveal.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final opening = _leaving != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (opening) _Sky(key: ValueKey(_leaving), ambiente: _leaving!),
        _Sky(
          key: ValueKey(_current),
          ambiente: _current!,
          reveal: opening ? _reveal : null,
          origin: _origin,
        ),
        if (opening)
          IgnorePointer(
            child: CustomPaint(
              painter: _RimPainter(
                _reveal,
                _origin,
                AmbientPalette.forAmbiente(_current!).accent,
              ),
            ),
          ),
      ],
    );
  }
}

/// One sky, the same shape in the tree whether it's opening or not.
class _Sky extends StatelessWidget {
  const _Sky({super.key, required this.ambiente, this.reveal, this.origin});

  final Ambiente ambiente;
  final Animation<double>? reveal;
  final Offset? origin;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: reveal == null ? null : _Circle(reveal!, origin),
    clipBehavior: reveal == null ? Clip.none : Clip.antiAlias,
    child: Starfield(ambiente: ambiente),
  );
}

Offset _originIn(Size size, Offset? origin) =>
    origin ?? Offset(size.width / 2, 0);

double _reach(Size size, Offset o) => [
  Offset.zero,
  Offset(size.width, 0),
  Offset(0, size.height),
  Offset(size.width, size.height),
].map((c) => (c - o).distance).reduce(math.max);

class _Circle extends CustomClipper<Path> {
  _Circle(this.reveal, this.origin) : super(reclip: reveal);

  final Animation<double> reveal;
  final Offset? origin;

  @override
  Path getClip(Size size) {
    final o = _originIn(size, origin);
    return Path()..addOval(
      Rect.fromCircle(center: o, radius: _reach(size, o) * reveal.value),
    );
  }

  @override
  bool shouldReclip(_Circle old) =>
      old.reveal != reveal || old.origin != origin;
}

/// A band of the new ambiente's light along the edge of the circle, fading
/// as it reaches the corners.
class _RimPainter extends CustomPainter {
  _RimPainter(this.reveal, this.origin, this.color) : super(repaint: reveal);

  final Animation<double> reveal;
  final Offset? origin;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final v = reveal.value;
    if (v <= 0 || v >= 1) return;
    final o = _originIn(size, origin);
    final r = _reach(size, o) * v;
    if (r < 1) return;
    const band = 56.0;
    final inner = math.max(0.0, (r - band) / r);
    final fade = math.sin(v * math.pi);
    canvas.drawCircle(
      o,
      r,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(
          o,
          r,
          [
            color.withValues(alpha: 0),
            color.withValues(alpha: 0.42 * fade),
            Colors.white.withValues(alpha: 0.30 * fade),
          ],
          [inner, 0.985, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.reveal != reveal || old.origin != origin || old.color != color;
}
