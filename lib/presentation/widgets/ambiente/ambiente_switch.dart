import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../l10n/l10n.dart';
import '../../state/ambiente_providers.dart';
import '../glass/glass.dart';
import '../pressable.dart';

/// Tsuki | Sunny: a pill of glass with a thumb of light that slides to the
/// ambiente the app is in, tinted with that half's own light (the moon's
/// blue, the sun's gold). Its two glyphs are drawn, not borrowed: a crescent
/// with a star, and a sun whose rays turn a little when it's chosen. The
/// new sky opens from the half you touch.
class AmbienteSwitch extends ConsumerWidget {
  const AmbienteSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(ambienteProvider);
    final l = context.l;
    final tsuki = current == Ambiente.tsuki;
    final light = tsuki ? AppColors.seron : SunnyColors.sol;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      // The rim around the halves answers too: the whole pill is the button.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          HapticFeedback.selectionClick();
          ref
              .read(ambienteActionsProvider)
              .switchTo(
                tsuki ? Ambiente.sunny : Ambiente.tsuki,
                from: d.globalPosition,
              );
        },
        child: GlassCard(
          radius: AppRadius.pill,
          padding: const EdgeInsets.all(5),
          child: SizedBox(
            height: 44,
            child: Stack(
              children: [
                // No overshoot: the thumb never leaves the pill.
                AnimatedAlign(
                  duration: AppMotion.slow,
                  curve: AppMotion.move,
                  alignment: tsuki
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  child: FractionallySizedBox(
                    widthFactor: 0.5,
                    heightFactor: 1,
                    child: TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: light),
                      duration: AppMotion.slow,
                      curve: AppMotion.move,
                      builder: (context, c, _) => _Thumb(light: c ?? light),
                    ),
                  ),
                ),
                // Fills the pill: the words sit in its middle, not its top.
                Positioned.fill(
                  child: Row(
                    children: [
                      Expanded(
                        child: _Half(
                          ambiente: Ambiente.tsuki,
                          label: l.ambienteTsuki,
                          hint: l.ambienteTsukiHint,
                          light: AppColors.seron,
                          selected: tsuki,
                        ),
                      ),
                      Expanded(
                        child: _Half(
                          ambiente: Ambiente.sunny,
                          label: l.ambienteSunny,
                          hint: l.ambienteSunnyHint,
                          light: SunnyColors.sol,
                          selected: !tsuki,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The lit half: a soft pane of the chosen light, brighter at the top, with
/// a fine rim and a glow under it.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.light});
  final Color light;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [light.withValues(alpha: 0.28), light.withValues(alpha: 0.1)],
      ),
      border: Border.all(color: light.withValues(alpha: 0.5), width: 1),
      boxShadow: [
        BoxShadow(
          color: light.withValues(alpha: 0.28),
          blurRadius: 16,
          spreadRadius: -6,
          offset: const Offset(0, 4),
        ),
      ],
    ),
  );
}

class _Half extends ConsumerWidget {
  const _Half({
    required this.ambiente,
    required this.label,
    required this.hint,
    required this.light,
    required this.selected,
  });

  final Ambiente ambiente;
  final String label;
  final String hint;

  /// Each half keeps its own light: the moon blue, the sun gold.
  final Color light;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tint = selected ? light : AppColors.lunaFaint;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $hint',
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.pill,
        haptic: false,
        // Any touch on the pill changes the ambiente, on either half: the lit
        // one too (it turns to the other), not only the other half's word.
        onTap: () {
          final box = context.findRenderObject() as RenderBox?;
          final from = box?.localToGlobal(box.size.center(Offset.zero));
          final to = selected
              ? (ambiente == Ambiente.tsuki ? Ambiente.sunny : Ambiente.tsuki)
              : ambiente;
          HapticFeedback.selectionClick();
          ref.read(ambienteActionsProvider).switchTo(to, from: from);
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // A quarter turn of the rays (or a tilt of the moon) as it lights.
            AnimatedRotation(
              turns: selected
                  ? 0
                  : (ambiente == Ambiente.sunny ? -0.125 : 0.06),
              duration: AppMotion.slow,
              curve: AppMotion.move,
              child: AnimatedScale(
                scale: selected ? 1.08 : 0.92,
                duration: AppMotion.normal,
                curve: AppMotion.move,
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: tint),
                  duration: AppMotion.normal,
                  builder: (context, c, _) => CustomPaint(
                    size: const Size.square(20),
                    painter: ambiente == Ambiente.tsuki
                        ? _MoonGlyph(c ?? tint, glow: selected)
                        : _SunGlyph(c ?? tint, glow: selected),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.fast,
                style: AppFonts.ui(
                  size: AppFontSize.bodyLg,
                  weight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? AppColors.luna : AppColors.lunaFaint,
                  letterSpacing: 0.4,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A crescent moon with a small four-point star beside it.
class _MoonGlyph extends CustomPainter {
  const _MoonGlyph(this.color, {required this.glow});
  final Color color;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(s * 0.44, s * 0.54);
    final r = s * 0.4;
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      Path()..addOval(
        Rect.fromCircle(
          center: c + Offset(r * 0.62, -r * 0.38),
          radius: r * 0.86,
        ),
      ),
    );
    if (glow) {
      canvas.drawPath(
        crescent,
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawPath(crescent, Paint()..color = color);
    _star(canvas, Offset(s * 0.8, s * 0.2), s * 0.13, color);
  }

  static void _star(Canvas canvas, Offset at, double r, Color color) {
    final k = r * 0.28;
    final path = Path()
      ..moveTo(at.dx, at.dy - r)
      ..quadraticBezierTo(at.dx + k, at.dy - k, at.dx + r, at.dy)
      ..quadraticBezierTo(at.dx + k, at.dy + k, at.dx, at.dy + r)
      ..quadraticBezierTo(at.dx - k, at.dy + k, at.dx - r, at.dy)
      ..quadraticBezierTo(at.dx - k, at.dy - k, at.dx, at.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MoonGlyph old) => old.color != color || old.glow != glow;
}

/// A round sun with eight short, rounded rays.
class _SunGlyph extends CustomPainter {
  const _SunGlyph(this.color, {required this.glow});
  final Color color;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final disc = s * 0.24;
    if (glow) {
      canvas.drawCircle(
        c,
        disc * 1.5,
        Paint()
          ..color = color.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawCircle(c, disc, Paint()..color = color);
    final ray = Paint()
      ..color = color
      ..strokeWidth = s * 0.1
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = math.pi / 4 * i;
      final d = Offset(math.cos(a), math.sin(a));
      // The diagonal rays a touch shorter: it reads rounder.
      final reach = i.isEven ? 0.47 : 0.42;
      canvas.drawLine(c + d * s * 0.36, c + d * s * reach, ray);
    }
  }

  @override
  bool shouldRepaint(_SunGlyph old) => old.color != color || old.glow != glow;
}
