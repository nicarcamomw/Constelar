import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game_guide.dart';
import '../../../l10n/l10n.dart';
import '../cover_tone.dart';
import '../pressable.dart';

/// The color of each metal.
Color logroColor(LogroTier? tier) => switch (tier) {
  LogroTier.platino => const Color(0xFFA9C8FF),
  LogroTier.oro => const Color(0xFFFFD98A),
  LogroTier.plata => const Color(0xFFCBD5EA),
  LogroTier.bronce => const Color(0xFFE0A27C),
  null => AppColors.seron,
};

/// An achievement: its star, its name and what it asks for. A tap marks it
/// as got, or not; under its veil, the first one only lifts it.
class LogroRow extends StatelessWidget {
  const LogroRow({
    super.key,
    required this.logro,
    required this.at,
    required this.veiled,
    required this.onMark,
    required this.onReveal,
    required this.now,
  });

  final Logro logro;

  /// The day it was got; null if it wasn't.
  final DateTime? at;
  final bool veiled;
  final ValueChanged<bool> onMark;
  final VoidCallback onReveal;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final on = at != null;
    final missable = logro.missable && !on && !veiled;
    return Semantics(
      container: true,
      checked: veiled ? null : on,
      button: veiled,
      child: Pressable(
        radius: 14,
        onTap: () {
          if (veiled) return onReveal();
          on ? HapticFeedback.selectionClick() : HapticFeedback.mediumImpact();
          onMark(!on);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              _Medal(color: logroColor(logro.tier), on: on, veiled: veiled),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      veiled ? l.logrosVeiled : logro.name,
                      style: AppFonts.ui(
                        size: AppFontSize.bodyLg,
                        weight: FontWeight.w600,
                        color: on ? AppColors.luna : AppColors.lunaDim,
                      ),
                    ),
                    Text(
                      veiled ? l.logrosVeiledBody : logro.what,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: on ? AppColors.lunaDim : AppColors.lunaFaint,
                      ),
                    ),
                    if (!on && !veiled)
                      if (logro.rarity case final r? when r < 10)
                        Text(
                          l.logrosRare(formatPercent(r < 1 ? 1 : r.round())),
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            weight: FontWeight.w600,
                            color: logroColor(LogroTier.platino),
                          ),
                        ),
                    if (missable)
                      Text(
                        l.logrosMissable,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          weight: FontWeight.w600,
                          color: logroColor(LogroTier.oro),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (at case final day?)
                Column(
                  children: [
                    Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: CoverTone.of(context, AppColors.seron),
                    ),
                    Text(
                      formatDay(day, now: now),
                      style: AppFonts.ui(
                        size: AppFontSize.micro,
                        color: AppColors.lunaFaint,
                      ),
                    ),
                  ],
                )
              else if (!veiled)
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.lunaFaint, width: 1.3),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Its star: lit once it's got, with a flash as it is.
class _Medal extends StatelessWidget {
  const _Medal({required this.color, required this.on, required this.veiled});
  final Color color;
  final bool on, veiled;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: on ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.slow,
    curve: AppMotion.enter,
    child: SizedBox.square(
      dimension: 38,
      child: Icon(
        veiled
            ? Icons.visibility_off_rounded
            : on
            ? Icons.star_rounded
            : Icons.star_outline_rounded,
        size: veiled ? 16 : 22,
        color: on
            ? Color.lerp(color, Colors.white, 0.55)
            : color.withValues(alpha: 0.6),
      ),
    ),
    builder: (context, v, child) =>
        CustomPaint(painter: _MedalPainter(color, v), child: child),
  );
}

class _MedalPainter extends CustomPainter {
  const _MedalPainter(this.color, this.lit);
  final Color color;
  final double lit;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    if (lit > 0) {
      // Its light, and a brighter one that passes as it's lit.
      final flash = 4 * lit * (1 - lit);
      final far = r * (1.32 + 0.5 * flash);
      canvas.drawCircle(
        c,
        far,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: (0.5 + 0.4 * flash) * lit),
              color.withValues(alpha: 0.13 * lit),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.72, 1],
          ).createShader(Rect.fromCircle(center: c, radius: far)),
      );
    }
    canvas.drawCircle(
      c,
      r - 0.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = color.withValues(alpha: 0.32 + 0.58 * lit),
    );
  }

  @override
  bool shouldRepaint(_MedalPainter old) => old.lit != lit || old.color != color;
}

/// How many of each metal: "1/4" beside its star.
class LogroTiers extends StatelessWidget {
  const LogroTiers(this.tiers, {super.key});
  final Map<LogroTier, (int, int)> tiers;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: AppSpacing.md,
    runSpacing: 4,
    children: [
      for (final MapEntry(key: t, value: (a, b)) in tiers.entries)
        Semantics(
          label: '${context.l.logroTier(t)}: ${context.l.logrosOf(a, b)}',
          excludeSemantics: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star_rounded, size: 15, color: logroColor(t)),
              const SizedBox(width: 3),
              Text(
                '$a/$b',
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaDim,
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
