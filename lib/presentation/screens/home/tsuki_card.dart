import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/seron.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/world_card.dart';
import '../../state/live_watch.dart';

/// Inicio's window onto Tsuki's worlds, as Sunny's cinema has its own: the
/// stars and hours, and the week's moons.
///
/// Shown once there's a world: before, "Tu primer mundo" invites one.
class TsukiCard extends ConsumerWidget {
  const TsukiCard({super.key});

  /// What lights a day in the week: a world moved forward, not merely kept
  /// (nor the hours it already had as it came: the streak's own rule).
  static const _forward = {
    SeronSource.horas,
    SeronSource.estrella,
    SeronSource.completo,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    // Kept up to date while it waits out of sight: the tap only shows it.
    final games = ref.watchLive(gamesProvider).value ?? const <Game>[];
    final stats = ref.watchLive(libraryStatsProvider);
    final today = ref.watch(todayProvider);
    final seron = ref.watchLive(seronEntriesProvider).value ?? const [];
    final arrivals = ref.watchLive(arrivalsProvider);

    var lit = 0, weekSeron = 0;
    for (final e in seron) {
      final d = daysAgo(today, e.at);
      if (d < 0 || d >= worldWeek) continue;
      weekSeron += e.amount;
      if (_forward.contains(e.source) && !(arrivals?.brought(e) ?? true)) {
        lit |= 1 << d;
      }
    }

    // The genre of the most stars.
    final genres = <String, int>{};
    for (final g in games) {
      if (!g.status.isStar) continue;
      for (final genre in g.genres) {
        genres[genre] = (genres[genre] ?? 0) + 1;
      }
    }
    final topGenre = genres.isEmpty
        ? null
        : (genres.entries.toList()..sort((a, b) => b.value - a.value))
              .first
              .key;

    return GlassCard(
      tint: AppColors.seron,
      glow: 0.6,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WorldTitle(
            '${l.ambienteTsuki} · ${l.tsukiEpithet}',
            color: AppColors.seron,
          ),
          const SizedBox(height: AppSpacing.md),
          WorldNumbers(
            onTap: () => context.push('/estadisticas'),
            numbers: [
              WorldNumber(
                value: stats.stars.toDouble(),
                label: l.statStars,
                icon: Icons.star_rounded,
                color: AppColors.terminado,
              ),
              WorldNumber(
                value: stats.totalHours,
                show: worldHours(context, stats.totalHours),
                label: l.statHours,
                icon: Icons.schedule_rounded,
                color: AppColors.seron,
              ),
              WorldNumber(
                value: stats.count(GameStatus.completo).toDouble(),
                label: l.statComplete,
                icon: Icons.workspace_premium_rounded,
                color: AppColors.completo,
              ),
            ],
          ),
          if (topGenre != null) ...[
            const SizedBox(height: AppSpacing.sm),
            WorldNote(l.movieTopGenre(l.genre(topGenre))),
          ],
          const SizedBox(height: AppSpacing.xl),
          WorldHeading(
            l.thisWeek,
            trailing: weekSeron > 0
                ? WorldTag(
                    l.homeWeekSeron(weekSeron),
                    icon: Icons.nightlight_round,
                    color: AppColors.seron,
                  )
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          WorldWeek(
            lit: lit,
            today: today,
            icon: Icons.nightlight_round,
            colors: const [AppColors.seron, AppColors.seronDeep],
          ),
          if (lit == 0) ...[
            const SizedBox(height: AppSpacing.sm),
            WorldNote(l.tsukiWeekQuiet),
          ],
        ],
      ),
    );
  }
}
