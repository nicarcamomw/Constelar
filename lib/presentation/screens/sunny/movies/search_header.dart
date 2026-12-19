import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';

/// Buscar's top in Sunny, centered: a sun half risen, the word in small
/// spaced letters, the page's line, and under it two strokes of light with
/// a diamond between them. While the field is being typed in ([focus]),
/// the diamond lights up and turns half round; it dims back when the
/// keyboard goes.
class SearchHeader extends StatefulWidget {
  const SearchHeader({
    super.key,
    required this.title,
    required this.line,
    required this.focus,
  });

  final String title;
  final String line;
  final FocusNode focus;

  @override
  State<SearchHeader> createState() => _SearchHeaderState();
}

class _SearchHeaderState extends State<SearchHeader>
    with SingleTickerProviderStateMixin {
  late final _lit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
    reverseDuration: const Duration(milliseconds: 550),
    value: widget.focus.hasFocus ? 1 : 0,
  );

  @override
  void initState() {
    super.initState();
    widget.focus.addListener(_focused);
  }

  @override
  void didUpdateWidget(SearchHeader old) {
    super.didUpdateWidget(old);
    if (old.focus != widget.focus) {
      old.focus.removeListener(_focused);
      widget.focus.addListener(_focused);
      _focused();
    }
  }

  void _focused() {
    final on = widget.focus.hasFocus;
    if (MediaQuery.disableAnimationsOf(context)) {
      _lit.value = on ? 1 : 0;
    } else if (on) {
      _lit.forward();
    } else {
      _lit.reverse();
    }
  }

  @override
  void dispose() {
    widget.focus.removeListener(_focused);
    _lit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Column(
      children: [
        const _Sun(),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(
            widget.title.toUpperCase(),
            style: AppFonts.ui(
              size: AppFontSize.micro,
              weight: FontWeight.w700,
              color: SunnyColors.sol,
              letterSpacing: 3,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.line,
          textAlign: TextAlign.center,
          style: AppFonts.display(size: 19.5, letterSpacing: 0),
        ),
        // The strokes are drawn once; only the diamond moves, on its own
        // layer.
        SizedBox(
          height: 26,
          width: double.infinity,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: const _Strokes(),
              foregroundPainter: _Diamond(_lit),
            ),
          ),
        ),
      ],
    ),
  );
}

/// A sun half risen, in a warm halo.
class _Sun extends StatelessWidget {
  const _Sun();

  @override
  Widget build(BuildContext context) => Container(
    width: 52,
    height: 52,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [
          SunnyColors.sol.withValues(alpha: 0.32),
          SunnyColors.solDeep.withValues(alpha: 0.08),
          SunnyColors.solDeep.withValues(alpha: 0),
        ],
        stops: const [0, 0.6, 1],
      ),
    ),
    child: const Icon(
      Icons.wb_twilight_rounded,
      size: 28,
      color: SunnyColors.sol,
    ),
  );
}

/// Where the line runs, and the room left for the diamond.
const _lineAt = 0.62;
const _gap = 14.0;
const _reach = 0.26;

class _Strokes extends CustomPainter {
  const _Strokes();

  static const _fade = LinearGradient(
    colors: [
      Color(0x00FF7E9D),
      SunnyColors.alba,
      SunnyColors.sol,
      SunnyColors.alba,
      Color(0x00FF7E9D),
    ],
    stops: [0, 0.3, 0.5, 0.7, 1],
  );

  void _stroke(Canvas canvas, Rect r, double y) {
    final shader = _fade.createShader(r);
    canvas
      ..drawLine(
        Offset(r.left, y),
        Offset(r.right, y),
        Paint()
          ..shader = shader
          ..strokeWidth = 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawLine(
        Offset(r.left, y),
        Offset(r.right, y),
        Paint()
          ..shader = shader
          ..strokeWidth = 1.3,
      );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, mid = w / 2, y = size.height * _lineAt;
    _stroke(
      canvas,
      Rect.fromLTRB(mid - w * _reach, 0, mid - _gap, size.height),
      y,
    );
    _stroke(
      canvas,
      Rect.fromLTRB(mid + _gap, 0, mid + w * _reach, size.height),
      y,
    );
  }

  @override
  bool shouldRepaint(_Strokes old) => false;
}

/// The diamond: an outline at rest; lit, it fills with light, glows wider
/// and turns half round (the same shape again, as a diamond does).
class _Diamond extends CustomPainter {
  _Diamond(this.lit) : super(repaint: lit);
  final Animation<double> lit;

  static final _spin = CurveTween(curve: Curves.easeInOutCubic);
  static final _glow = CurveTween(curve: Curves.easeOut);

  final _halo = Paint();
  final _fill = Paint();
  final _edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.3;

  @override
  void paint(Canvas canvas, Size size) {
    final t = lit.value;
    final turn = _spin.transform(t);
    final g = _glow.transform(t);
    final d = 4.2 + 1.2 * g;
    final r = Rect.fromLTRB(-d, -d, d, d);
    _halo
      ..color = SunnyColors.sol.withValues(alpha: 0.4 + 0.35 * g)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 + 6 * g);
    _fill.color = Color.lerp(
      const Color(0x00FFB547),
      const Color(0xFFFFE2B0),
      g,
    )!;
    _edge.color = Color.lerp(SunnyColors.sol, const Color(0xFFFFE9C4), g)!;
    canvas
      ..save()
      ..translate(size.width / 2, size.height * _lineAt)
      ..rotate(math.pi / 4 + math.pi * turn)
      ..drawRect(r.inflate(1.5 * g), _halo)
      ..drawRect(r, _fill)
      ..drawRect(r, _edge)
      ..restore();
  }

  @override
  bool shouldRepaint(_Diamond old) => old.lit != lit;
}
