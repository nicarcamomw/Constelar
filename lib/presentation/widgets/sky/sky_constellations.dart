import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../l10n/l10n.dart';
import 'glow_batch.dart';

/// A real constellation, its stars as fractions of a square (0..1), how
/// bright each is (0..1), and the lines of its figure.
class RealConstellation {
  const RealConstellation(this.name, this.stars, this.lines);

  /// Its name, in the app's language.
  final String Function(AppLocalizations l) name;
  final List<(double, double, double)> stars;
  final List<(int, int)> lines;
}

String _orion(AppLocalizations l) => l.constelacionOrion;
String _osaMayor(AppLocalizations l) => l.constelacionOsaMayor;
String _casiopea(AppLocalizations l) => l.constelacionCasiopea;
String _cruzDelSur(AppLocalizations l) => l.constelacionCruzDelSur;
String _escorpio(AppLocalizations l) => l.constelacionEscorpio;
String _lira(AppLocalizations l) => l.constelacionLira;

/// The ones everybody can find, north and south.
const realConstellations = [
  RealConstellation(
    _orion,
    [
      (0.22, 0.12, 1.0), // Betelgeuse
      (0.74, 0.17, 0.7), // Bellatrix
      (0.48, 0.0, 0.4), // Meissa
      (0.38, 0.5, 0.65), // Alnitak
      (0.49, 0.53, 0.7), // Alnilam
      (0.6, 0.56, 0.65), // Mintaka
      (0.3, 0.92, 0.6), // Saiph
      (0.8, 0.86, 1.0), // Rigel
    ],
    [(0, 2), (2, 1), (0, 3), (1, 5), (3, 4), (4, 5), (3, 6), (5, 7)],
  ),
  RealConstellation(
    _osaMayor,
    [
      (0.0, 0.3, 0.6),
      (0.18, 0.24, 0.65),
      (0.35, 0.3, 0.6),
      (0.5, 0.4, 0.5),
      (0.54, 0.64, 0.7),
      (0.84, 0.7, 0.7),
      (0.9, 0.45, 0.75),
    ],
    [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 3)],
  ),
  RealConstellation(
    _casiopea,
    [
      (0.0, 0.32, 0.7),
      (0.25, 0.72, 0.75),
      (0.5, 0.46, 0.8),
      (0.75, 0.78, 0.65),
      (1.0, 0.36, 0.6),
    ],
    [(0, 1), (1, 2), (2, 3), (3, 4)],
  ),
  RealConstellation(
    _cruzDelSur,
    [
      (0.5, 0.0, 0.7), // Gacrux
      (0.48, 1.0, 1.0), // Acrux
      (0.12, 0.46, 0.85), // Mimosa
      (0.86, 0.52, 0.6), // Imai
      (0.64, 0.66, 0.35),
    ],
    [(0, 1), (2, 3)],
  ),
  RealConstellation(
    _escorpio,
    [
      (0.0, 0.08, 0.55),
      (0.08, 0.0, 0.5),
      (0.14, 0.16, 0.6),
      (0.26, 0.28, 1.0), // Antares
      (0.36, 0.4, 0.55),
      (0.42, 0.54, 0.5),
      (0.48, 0.7, 0.55),
      (0.6, 0.84, 0.6),
      (0.76, 0.9, 0.55),
      (0.9, 0.82, 0.7),
      (0.94, 0.68, 0.75), // Shaula
    ],
    [
      (0, 2),
      (1, 2),
      (2, 3),
      (3, 4),
      (4, 5),
      (5, 6),
      (6, 7),
      (7, 8),
      (8, 9),
      (9, 10),
    ],
  ),
  RealConstellation(
    _lira,
    [
      (0.5, 0.0, 1.0), // Vega
      (0.4, 0.34, 0.45),
      (0.62, 0.36, 0.45),
      (0.34, 0.86, 0.5),
      (0.66, 0.88, 0.5),
    ],
    [(0, 1), (0, 2), (1, 2), (1, 3), (2, 4), (3, 4)],
  ),
];

/// Where a constellation was asked for (a long press on the sky), and a
/// count so the same spot twice still starts a new one.
abstract final class SkyConstellations {
  static final request = ValueNotifier<(Offset, int)?>(null);
  static var _n = 0;

  static void show(Offset globalPosition) =>
      request.value = (globalPosition, ++_n);
}

/// Over the sky: the asked-for constellation draws its lines star to star,
/// its stars light up with its name under it, it holds a moment and fades.
/// Costs nothing while none is showing.
class ConstellationOverlay extends StatefulWidget {
  const ConstellationOverlay({super.key, required this.accent});

  final Color accent;

  @override
  State<ConstellationOverlay> createState() => _ConstellationOverlayState();
}

class _ConstellationOverlayState extends State<ConstellationOverlay>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5200),
    // With reduced motion too it stays as long: hurried, it would be gone
    // in a blink. It's just there, whole, instead of being traced.
    animationBehavior: AnimationBehavior.preserve,
  );
  var _still = false;
  RealConstellation? _shown;
  Offset? _at;
  var _next = 0;

  @override
  void initState() {
    super.initState();
    SkyConstellations.request.addListener(_onRequest);
  }

  void _onRequest() {
    final r = SkyConstellations.request.value;
    if (r == null || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final still = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _still = still;
      _at = box.globalToLocal(r.$1);
      _shown = realConstellations[_next++ % realConstellations.length];
    });
    _c.forward(from: still ? _ConstellationPainter.drawn : 0);
  }

  @override
  void dispose() {
    SkyConstellations.request.removeListener(_onRequest);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final at = _at;
    if (shown == null || at == null) return const SizedBox.expand();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ConstellationPainter(
            shown,
            shown.name(context.l),
            at,
            _c,
            widget.accent,
            Directionality.of(context),
            still: _still,
          ),
        ),
      ),
    );
  }
}

class _ConstellationPainter extends CustomPainter {
  _ConstellationPainter(
    this.c,
    this.name,
    this.at,
    this.t,
    this.accent,
    this.dir, {
    required this.still,
  }) : super(repaint: t);

  final RealConstellation c;
  final String name;
  final Offset at;
  final Animation<double> t;
  final Color accent;
  final TextDirection dir;

  /// Its stars hold their light instead of twinkling.
  final bool still;

  /// How far through it's all drawn.
  static const drawn = 0.3;

  static final _glows = GlowBatch(12);
  static final _cores = GlowBatch(12, sprite: () => CoreSprite.image);
  static final _line = Paint()..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v <= 0 || v >= 1) return;
    // Drawn in, held, faded out.
    final draw = (v / drawn).clamp(0.0, 1.0);
    final fade = v < 0.78 ? 1.0 : 1 - (v - 0.78) / 0.22;
    final side = math.min(size.shortestSide * 0.62, 260.0);
    final origin = Offset(
      (at.dx - side / 2).clamp(16.0, size.width - side - 16),
      (at.dy - side / 2).clamp(80.0, math.max(80.0, size.height - side - 160)),
    );
    Offset p(int i) =>
        origin + Offset(c.stars[i].$1 * side, c.stars[i].$2 * side);

    // The lines, one after another, as if traced by a finger.
    final n = c.lines.length;
    final lit = <int>{};
    for (var k = 0; k < n; k++) {
      final share = (draw * n - k).clamp(0.0, 1.0);
      if (share <= 0) continue;
      final (a, b) = c.lines[k];
      lit.add(a);
      if (share >= 1) lit.add(b);
      final pa = p(a), pb = p(b);
      final end = Offset.lerp(pa, pb, share)!;
      canvas
        ..drawLine(
          pa,
          end,
          _line
            ..strokeWidth = 5
            ..color = accent.withValues(alpha: 0.08 * fade),
        )
        ..drawLine(
          pa,
          end,
          _line
            ..strokeWidth = 1.1
            ..color = accent.withValues(alpha: 0.6 * fade),
        );
    }

    // Its stars: each lights as a line reaches it, twinkling softly.
    for (var i = 0; i < c.stars.length && i < _glows.length; i++) {
      final on = lit.contains(i) || draw >= 1;
      final b = c.stars[i].$3;
      final tw = still ? 1.0 : 0.85 + 0.15 * math.sin(v * 40 + i * 1.7);
      final pi = p(i);
      _glows.set(
        i,
        pi.dx,
        pi.dy,
        on ? 8 + 10 * b : 0,
        accent.toARGB32() & 0xFFFFFF,
        0.45 * fade * tw,
      );
      _cores.set(i, pi.dx, pi.dy, on ? 1.6 + 1.8 * b : 0, 0xFFFFFF, fade * tw);
    }
    for (var i = c.stars.length; i < _glows.length; i++) {
      _glows.set(i, 0, 0, 0, 0, 0);
      _cores.set(i, 0, 0, 0, 0, 0);
    }
    _glows.draw(canvas);
    _cores.draw(canvas);

    // Its name, under it, once it's drawn.
    final nameFade = ((draw - 0.6) / 0.4).clamp(0.0, 1.0) * fade;
    if (nameFade > 0) {
      final tp = TextPainter(
        text: TextSpan(
          text: name.toUpperCase(),
          style: AppFonts.label(
            color: AppColors.luna.withValues(alpha: 0.85 * nameFade),
          ),
        ),
        textDirection: dir,
      )..layout();
      tp.paint(canvas, origin + Offset(side / 2 - tp.width / 2, side + 18));
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(_ConstellationPainter old) =>
      old.c != c ||
      old.name != name ||
      old.at != at ||
      old.accent != accent ||
      old.still != still;
}
