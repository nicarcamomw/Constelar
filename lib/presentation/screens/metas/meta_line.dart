import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/stats/metas.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/glass/glass.dart';

extension MetaLook on MetaKind {
  IconData get icon => switch (this) {
    MetaKind.mundos => Icons.star_rounded,
    MetaKind.horas || MetaKind.horasSunny => Icons.schedule_rounded,
    MetaKind.peliculas => Icons.local_movies_rounded,
    MetaKind.series => Icons.live_tv_rounded,
  };

  Color get color => switch (this) {
    MetaKind.mundos => AppColors.terminado,
    MetaKind.horas => AppColors.seron,
    MetaKind.peliculas => SunnyColors.sol,
    MetaKind.series => SunnyColors.solDeep,
    MetaKind.horasSunny => SunnyColors.alba,
  };

  String name(AppLocalizations l) => switch (this) {
    MetaKind.mundos => l.metaMundos,
    MetaKind.horas => l.metaHoras,
    MetaKind.peliculas => l.metaPeliculas,
    MetaKind.series => l.metaSeries,
    MetaKind.horasSunny => l.metaHorasSunny,
  };

  /// "50", or "120 h".
  String amount(int n) => isHours ? formatHours(n.toDouble()) : '$n';
}

/// How a goal is going, in words: what's left and how often, never a
/// scolding.
String metaPaceText(AppLocalizations l, Meta meta, MetaPace pace) {
  if (pace.done) return l.metaDone;
  if (pace.ended) return l.metaEnded;
  if (!pace.started) return l.metaStarts;
  final rate = metaRateText(l, meta.kind, pace);
  // "Faltan 3", on its own.
  if (!pace.onPace && pace.every == MetaEvery.left) {
    return rate[0].toUpperCase() + rate.substring(1);
  }
  return pace.onPace
      ? l.metaPaceBoth(l.metaOnPace, rate)
      : l.metaToGetThere(rate);
}

/// "4 por semana".
String metaRateText(AppLocalizations l, MetaKind kind, MetaPace pace) {
  final n = kind.amount(pace.n);
  return switch (pace.every) {
    MetaEvery.day => l.metaPerDay(n),
    MetaEvery.week => l.metaPerWeek(n),
    MetaEvery.month => l.metaPerMonth(n),
    MetaEvery.months => l.metaEveryMonths(kind.amount(1), pace.n),
    MetaEvery.left when kind.isHours => l.metaHoursLeft(n),
    MetaEvery.left => l.metaLeft(pace.n),
  };
}

/// A goal in half a line: its icon says what it counts.
class MetaShort extends StatelessWidget {
  const MetaShort({super.key, required this.meta, required this.value});

  final Meta meta;
  final int value;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final kind = meta.kind;
    final done = value >= meta.target;
    final color = done ? AppColors.terminado : kind.color;
    final progress = l.metaProgress('$value', kind.amount(meta.target));
    return Semantics(
      label: '${kind.name(l)}: $progress',
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle_rounded : kind.icon,
            size: 18,
            color: color,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  progress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    weight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                GlowProgress(
                  value: value / meta.target,
                  color: color,
                  height: 4,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A goal: what it counts, how far along, and where an even year would be
/// by today (the mark on its bar).
class MetaLine extends StatelessWidget {
  const MetaLine({
    super.key,
    required this.meta,
    required this.value,
    required this.now,
  });

  final Meta meta;
  final int value;
  final DateTime now;

  static const _bar = 6.0;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final kind = meta.kind;
    final pace = MetaPace.of(meta, value, now);
    final color = pace.done ? AppColors.terminado : kind.color;
    final even = pace.started && !pace.ended && !pace.done;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                pace.done ? Icons.check_circle_rounded : kind.icon,
                size: 18,
                color: color,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  kind.name(l),
                  style: AppFonts.ui(weight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                l.metaProgress('$value', kind.amount(meta.target)),
                style: AppFonts.ui(weight: FontWeight.w700, color: color),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ExcludeSemantics(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                GlowProgress(
                  value: value / meta.target,
                  color: color,
                  height: _bar,
                ),
                if (even)
                  Positioned.fill(
                    top: -3,
                    bottom: -3,
                    child: Align(
                      alignment: AlignmentDirectional(pace.today * 2 - 1, 0),
                      child: Container(
                        width: 2,
                        decoration: BoxDecoration(
                          color: AppColors.luna.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm - 2),
          Text(
            metaPaceText(l, meta, pace),
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaDim,
            ),
          ),
        ],
      ),
    );
  }
}
