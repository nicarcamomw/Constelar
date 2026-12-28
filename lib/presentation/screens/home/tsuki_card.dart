import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/seron.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/pressable.dart';
import '../../widgets/world_card.dart';
import '../../state/live_watch.dart';
import '../../widgets/glass/glass_controls.dart';

/// Inicio's window onto Tsuki's worlds, as Sunny's cinema has its own: the
/// stars and hours, the week's moons, the latest worlds, and a way in.
/// What's under way has its own place below (Jugando ahora).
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

  static const _coverWidth = 80.0;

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

    final recent = [...games]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return GlassCard(
      tint: AppColors.seron,
      glow: 0.6,
      // Its last line is a text button, which brings its own air below.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.sm,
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
          const SizedBox(height: AppSpacing.xl),
          WorldHeading(l.cineRecent),
          const SizedBox(height: AppSpacing.md),
          WorldRecentRow(
            height: _coverWidth / kCoverAspect,
            count: recent.length.clamp(0, 10),
            itemBuilder: (context, i) {
              final g = recent[i];
              return Semantics(
                button: true,
                label: g.title,
                excludeSemantics: true,
                child: Pressable(
                  radius: AppRadius.chip,
                  onTap: () => context.push('/juego/${g.id}'),
                  child: GameCover(game: g, width: _coverWidth),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: SeeAll(
              label: l.navLibrary,
              color: AppColors.seron,
              onTap: () => context.go('/biblioteca'),
              tall: true,
            ),
          ),
        ],
      ),
    );
  }
}
