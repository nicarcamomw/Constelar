import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/sunny/la_mancha.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';

/// What a tap on La Mancha opens: Sunny's dead zone and who lives in it,
/// still sealed.
Future<void> showLaManchaSheet(BuildContext context) {
  HapticFeedback.mediumImpact();
  return showGlassSheet(context, builder: (_) => const LaManchaSheet());
}

class LaManchaSheet extends StatelessWidget {
  const LaManchaSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    const d = LaMancha.dweller;
    final rarity = d.rarity.color;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${l.manchaName} · ${LaMancha.kanji}'.toUpperCase(),
            textAlign: TextAlign.center,
            style: AppFonts.label(color: SunnyColors.sol),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Center(child: _Ember()),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l.manchaHere.toUpperCase(),
            textAlign: TextAlign.center,
            style: AppFonts.label(),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                l.manchaDweller,
                style: AppFonts.display(size: AppFontSize.display),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(d.kanji, style: AppFonts.kanji(size: AppFontSize.headline)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l.manchaEpithet,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.title,
              color: AppColors.lunaDim,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: rarity.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.chip),
                border: Border.all(color: rarity.withValues(alpha: 0.5)),
              ),
              child: Text(
                '${d.rarity.label} · ${l.rarityName(d.rarity)}',
                style: AppFonts.ui(
                  size: AppFontSize.body,
                  weight: FontWeight.w600,
                  color: rarity,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final p in [l.manchaLoreLight, l.manchaLoreDweller]) ...[
            Text(
              p,
              style: AppFonts.ui(
                size: AppFontSize.bodyLg,
                color: AppColors.lunaDim,
                height: 1.5,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            '“${l.manchaHint}”',
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.body,
              color: SunnyColors.alba,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l.manchaSealed,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaFaint,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// The dead zone, seen up close: a black hole in the light with an ember
/// breathing in its depth.
class _Ember extends StatelessWidget {
  const _Ember();

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    // Painted once: the breathing only scales and fades the picture.
    Widget glow = const RepaintBoundary(
      child: SizedBox.square(
        dimension: 112,
        child: CustomPaint(painter: _EmberPainter()),
      ),
    );
    if (!still) {
      glow = glow
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(
            begin: 0.96,
            end: 1.04,
            duration: 2600.ms,
            curve: Curves.easeInOut,
          )
          .custom(
            duration: 2600.ms,
            builder: (context, v, child) =>
                Opacity(opacity: 0.75 + 0.25 * v, child: child),
          );
    }
    return Semantics(label: context.l.manchaSemantics, child: glow);
  }
}

class _EmberPainter extends CustomPainter {
  const _EmberPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    // The light around it, then the hole, then the ember.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r,
          const [Color(0x00000000), Color(0x66FF7A2F), Color(0x00FFB547)],
          const [0.45, 0.62, 1],
        ),
    );
    canvas.drawCircle(
      c,
      r * 0.58,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r * 0.58,
          const [Color(0xFF020101), Color(0xFF0B0405), Color(0xFF3A1206)],
          const [0, 0.7, 1],
        ),
    );
    canvas.drawCircle(
      c,
      r * 0.3,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          r * 0.3,
          const [Color(0xCCFF7326), Color(0x66D91F0A), Color(0x00D91F0A)],
          const [0, 0.35, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_EmberPainter old) => false;
}
