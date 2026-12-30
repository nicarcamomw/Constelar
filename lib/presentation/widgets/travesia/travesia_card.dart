import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/festivity.dart';
import '../../../domain/travesias/travesia.dart';
import '../../../l10n/l10n.dart';
import '../glass/glass.dart';
import '../glow_decoration.dart';
import '../season/festivity_glyph.dart';

extension TravesiaLook on Travesia {
  IconData get icon => switch (kind) {
    TravesiaKind.horas => Icons.schedule_rounded,
    TravesiaKind.dias => Icons.calendar_month_rounded,
    TravesiaKind.terminar => Icons.star_rounded,
    TravesiaKind.completar => Icons.done_all_rounded,
    TravesiaKind.genero => Icons.blur_on_rounded,
    TravesiaKind.peliculas => Icons.local_movies_rounded,
    TravesiaKind.horasSunny => Icons.schedule_rounded,
    TravesiaKind.diasSunny => Icons.calendar_month_rounded,
    TravesiaKind.serie => Icons.live_tv_rounded,
    TravesiaKind.generoSunny => Icons.local_activity_rounded,
    TravesiaKind.guardada => Icons.bookmark_rounded,
    TravesiaKind.clasico => Icons.theaters_rounded,
  };

  /// A festivity's wears its own light, whatever it asks.
  Color get color => switch (festivity) {
    Festivity.christmas => const Color(0xFFFF8E86),
    Festivity.newYear => AppColors.completo,
    Festivity.valentine => const Color(0xFFFF9AC8),
    Festivity.halloween => AppColors.brasa,
    null => _kindColor,
  };

  Color get _kindColor => switch (kind) {
    TravesiaKind.horas => AppColors.seron,
    TravesiaKind.dias => AppColors.astral,
    TravesiaKind.terminar => AppColors.terminado,
    TravesiaKind.completar => AppColors.completo,
    TravesiaKind.genero => const Color(0xFFFF9AC8),
    TravesiaKind.peliculas || TravesiaKind.horasSunny => SunnyColors.sol,
    TravesiaKind.diasSunny || TravesiaKind.generoSunny => SunnyColors.alba,
    TravesiaKind.guardada => SunnyColors.lavanda,
    TravesiaKind.serie || TravesiaKind.clasico => SunnyColors.solDeep,
  };

  /// What it pays, in its world's light.
  Color get pays => isSunny ? SunnyColors.sol : AppColors.seron;
}

/// One Travesía: what it asks, how far along, what it pays.
class TravesiaCard extends StatelessWidget {
  const TravesiaCard({
    super.key,
    required this.travesia,
    required this.progress,
  });

  final Travesia travesia;
  final int progress;

  @override
  Widget build(BuildContext context) {
    final t = travesia;
    final done = t.isDone;
    final c = done ? AppColors.terminado : t.color;
    final shown = progress > t.target ? t.target : progress;
    final festivity = t.festivity;
    return GlassCard(
      tint: done || festivity != null ? c : null,
      glow: done
          ? 0.35
          : festivity != null
          ? 0.25
          : 0,
      padding: EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: GlowDecoration(
              shape: BoxShape.circle,
              color: c.withValues(alpha: 0.14),
              border: Border.all(color: c.withValues(alpha: 0.5)),
              boxShadow: [
                BoxShadow(
                  color: c.withValues(alpha: done ? 0.4 : 0.15),
                  blurRadius: 14,
                ),
              ],
            ),
            child: festivity != null && !done
                ? Center(child: FestivityGlyph(festivity, color: c, size: 24))
                : Icon(done ? Icons.check_rounded : t.icon, size: 22, color: c),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l.travesiaTitle(t),
                        // A long goal reads whole, not cut (three lines
                        // with the biggest text).
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.ui(
                          size: AppFontSize.title,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '+${formatSeron(t.reward)}',
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        weight: FontWeight.w700,
                        color: done ? AppColors.terminado : t.pays,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  context.l.travesiaDescription(t),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: GlowProgress(
                        value: t.target == 0 ? 1 : shown / t.target,
                        color: c,
                        height: 6,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      done ? context.l.completedLabel : '$shown / ${t.target}',
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: done ? AppColors.terminado : AppColors.lunaFaint,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A Travesía as one line among others in a card, for Inicio: what it asks
/// and pays, and how far along.
class TravesiaLine extends StatelessWidget {
  const TravesiaLine({
    super.key,
    required this.travesia,
    required this.progress,
    this.left,
  });

  final Travesia travesia;
  final int progress;

  /// How long it still stands, when that isn't as long as the others.
  final String? left;

  @override
  Widget build(BuildContext context) {
    final t = travesia;
    final done = t.isDone;
    final c = done ? AppColors.terminado : t.color;
    final shown = progress > t.target ? t.target : progress;
    final festivity = t.festivity;
    final where = done ? context.l.completedLabel : '$shown / ${t.target}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.withValues(alpha: 0.14),
              border: Border.all(color: c.withValues(alpha: 0.4)),
            ),
            child: festivity != null && !done
                ? FestivityGlyph(festivity, color: c, size: 18)
                : Icon(done ? Icons.check_rounded : t.icon, size: 16, color: c),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l.travesiaDescription(t),
                        // A long goal reads whole, not cut (three lines
                        // with the biggest text).
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.ui(
                          size: AppFontSize.body,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '+${formatSeron(t.reward)}',
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        weight: FontWeight.w700,
                        color: done ? AppColors.terminado : t.pays,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: GlowProgress(
                        value: t.target == 0 ? 1 : shown / t.target,
                        color: c,
                        height: 4,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.45,
                      ),
                      child: Text(
                        left == null ? where : '$where · $left',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: done
                              ? AppColors.terminado
                              : AppColors.lunaFaint,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
