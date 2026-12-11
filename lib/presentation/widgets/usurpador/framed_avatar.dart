import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/ambient_palette.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/progress/avatar_frame.dart';
import '../../state/seron_providers.dart';
import '../sky/baked_paint.dart';
import 'usurpador_visuals.dart';

extension AvatarFrameLook on AvatarFrame {
  Color get color => switch (this) {
    AvatarFrame.luz => AppColors.seron,
    AvatarFrame.orbita => AppColors.seron,
    AvatarFrame.brujula => AppColors.terminado,
    AvatarFrame.archivo => AppColors.astral,
    AvatarFrame.constelacion => AppColors.luna,
    AvatarFrame.heraldo => const Color(0xFFBFD6FF),
    AvatarFrame.brasa => AppColors.brasa,
  };

  /// The same frame in Sunny's light: gold where Tsuki has blue.
  Color get sunnyColor => switch (this) {
    AvatarFrame.luz => SunnyColors.sol,
    AvatarFrame.orbita => SunnyColors.sol,
    AvatarFrame.brujula => SunnyColors.solDeep,
    AvatarFrame.archivo => SunnyColors.alba,
    AvatarFrame.constelacion => SunnyColors.corazon,
    AvatarFrame.heraldo => const Color(0xFFFFD9B0),
    AvatarFrame.brasa => AppColors.brasa,
  };

  /// Its color in [ambiente].
  Color colorIn(Ambiente ambiente) =>
      ambiente == Ambiente.sunny ? sunnyColor : color;
}

/// The Controller's avatar: the face they wear (or Tsuki's kanji while
/// they have none) inside the frame their rank opened. [frame] overrides
/// the one worn, for previews.
class FramedAvatar extends ConsumerWidget {
  const FramedAvatar({super.key, this.size = 44, this.frame});

  /// The portrait's diameter; the frame reaches a little beyond it.
  final double size;
  final AvatarFrame? frame;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usurpador = ref.watch(avatarUsurpadorProvider);
    final AvatarFrame f = frame ?? ref.watch(avatarFrameProvider);
    // Tsuki's blue in Tsuki, Sunny's gold in Sunny.
    final sunny = AmbientScope.of(context) == Ambiente.sunny;
    final box = size * 1.42;
    final color = f.colorIn(sunny ? Ambiente.sunny : Ambiente.tsuki);
    final light = sunny ? SunnyColors.corazon : AppColors.luna;
    return SizedBox.square(
      dimension: box,
      child: Stack(
        children: [
          Center(
            child: usurpador != null
                ? UsurpadorAvatar(usurpador: usurpador, size: size)
                : Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: sunny
                            ? const [SunnyColors.arrebol, SunnyColors.ocaso]
                            : const [AppColors.nebulosa, AppColors.abismo],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '面',
                      style: AppFonts.kanji(
                        size: size * 0.45,
                        color: sunny ? SunnyColors.corazon : AppColors.luna,
                      ),
                    ),
                  ),
          ),
          // The frame and its glow, painted once and then only drawn: the
          // sky moves behind it all the time, and its blurs were done again
          // on every frame, twice (here and on the Perfil tab).
          Positioned.fill(
            child: IgnorePointer(
              child: BakedPaint(
                painter: AvatarFramePainter(
                  f,
                  size / 2,
                  color: color,
                  light: light,
                ),
                bleed: size * 0.32,
                maxScale: 3,
                cacheKey: ('avatarFrame', f, size, color, light),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws a frame around a circle of radius [r] centred in its box.
class AvatarFramePainter extends CustomPainter {
  AvatarFramePainter(
    this.frame,
    this.r, {
    Color? color,
    this.light = AppColors.luna,
  }) : color = color ?? frame.color;

  final AvatarFrame frame;
  final double r;

  /// The frame's light (its ambiente's own) and the small moon's.
  final Color color;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final u = r / 22; // one unit at the 44 px avatar
    Paint stroke(double w, {double a = 0.85}) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * u
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: a);
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * u
      ..color = color.withValues(alpha: 0.35)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * u);
    Offset at(double angle, double radius) =>
        c + Offset(math.cos(angle), math.sin(angle)) * radius;

    // Every frame keeps the ring of light; ranks add to it.
    canvas.drawCircle(c, r + 1.5 * u, glow);
    canvas.drawCircle(c, r + 1.5 * u, stroke(1.4));

    switch (frame) {
      case AvatarFrame.luz:
        break;
      case AvatarFrame.orbita:
        // A thin orbit and a small moon on it.
        final orbit = r + 6 * u;
        const dashes = 36;
        for (var i = 0; i < dashes; i += 2) {
          final a0 = i * 2 * math.pi / dashes,
              a1 = (i + 1) * 2 * math.pi / dashes;
          canvas.drawArc(
            Rect.fromCircle(center: c, radius: orbit),
            a0,
            a1 - a0,
            false,
            stroke(0.8, a: 0.6),
          );
        }
        final moon = at(-math.pi / 4, orbit);
        canvas.drawCircle(moon, 2.6 * u, Paint()..color = light);
        canvas.drawCircle(
          moon,
          4 * u,
          Paint()
            ..color = light.withValues(alpha: 0.3)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * u),
        );
      case AvatarFrame.brujula:
        // Ticks at the four winds, the north one a diamond.
        for (var k = 0; k < 4; k++) {
          final a = -math.pi / 2 + k * math.pi / 2;
          canvas.drawLine(
            at(a, r + 3.5 * u),
            at(a, r + (k == 0 ? 6 : 8) * u),
            stroke(1.4),
          );
        }
        for (var k = 0; k < 8; k++) {
          final a = -math.pi / 2 + math.pi / 4 + k * math.pi / 2;
          canvas.drawLine(
            at(a, r + 3.5 * u),
            at(a, r + 5.5 * u),
            stroke(0.8, a: 0.5),
          );
        }
        final n = at(-math.pi / 2, r + 8.5 * u);
        canvas.drawPath(
          Path()
            ..moveTo(n.dx, n.dy - 3 * u)
            ..lineTo(n.dx + 2 * u, n.dy)
            ..lineTo(n.dx, n.dy + 3 * u)
            ..lineTo(n.dx - 2 * u, n.dy)
            ..close(),
          Paint()..color = color,
        );
      case AvatarFrame.archivo:
        // A second ring, bound to the first by small clasps.
        canvas.drawCircle(c, r + 5.5 * u, stroke(1.1, a: 0.7));
        for (var k = 0; k < 6; k++) {
          final a = -math.pi / 2 + k * math.pi / 3;
          canvas.drawLine(at(a, r + 1.5 * u), at(a, r + 5.5 * u), stroke(1.6));
        }
      case AvatarFrame.constelacion:
        // Six small stars around, joined by faint lines.
        final pts = [
          for (var k = 0; k < 6; k++)
            at(-math.pi / 2 + k * math.pi / 3 + 0.25, r + 6.5 * u),
        ];
        for (var k = 0; k < pts.length; k++) {
          canvas.drawLine(
            pts[k],
            pts[(k + 1) % pts.length],
            stroke(0.6, a: 0.25),
          );
        }
        for (final p in pts) {
          _star(canvas, p, 2.8 * u, color);
        }
      case AvatarFrame.heraldo:
        // Rays reaching out, long and short in turn.
        for (var k = 0; k < 16; k++) {
          final a = -math.pi / 2 + k * math.pi / 8;
          canvas.drawLine(
            at(a, r + 4 * u),
            at(a, r + (k.isEven ? 10 : 7) * u),
            stroke(k.isEven ? 1.3 : 0.9, a: k.isEven ? 0.9 : 0.55),
          );
        }
      case AvatarFrame.brasa:
        // Tongues of ember fire around the ring.
        final fire = Paint()..color = color.withValues(alpha: 0.9);
        final heat = Paint()
          ..color = color.withValues(alpha: 0.45)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * u);
        canvas.drawCircle(
          c,
          r + 4 * u,
          heat
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5 * u,
        );
        for (var k = 0; k < 12; k++) {
          final a = -math.pi / 2 + k * math.pi / 6;
          final len = (k.isEven ? 8.5 : 6) * u;
          final base1 = at(a - 0.13, r + 2.5 * u),
              base2 = at(a + 0.13, r + 2.5 * u);
          canvas.drawPath(
            Path()
              ..moveTo(base1.dx, base1.dy)
              ..quadraticBezierTo(
                at(a - 0.05, r + len * 0.7).dx,
                at(a - 0.05, r + len * 0.7).dy,
                at(a, r + len).dx,
                at(a, r + len).dy,
              )
              ..quadraticBezierTo(
                at(a + 0.05, r + len * 0.7).dx,
                at(a + 0.05, r + len * 0.7).dy,
                base2.dx,
                base2.dy,
              )
              ..close(),
            fire,
          );
        }
    }
  }

  static void _star(Canvas canvas, Offset p, double s, Color color) {
    canvas.drawPath(
      Path()
        ..moveTo(p.dx, p.dy - s)
        ..quadraticBezierTo(p.dx, p.dy, p.dx + s, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + s)
        ..quadraticBezierTo(p.dx, p.dy, p.dx - s, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - s)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(AvatarFramePainter old) =>
      old.frame != frame ||
      old.r != r ||
      old.color != color ||
      old.light != light;
}
