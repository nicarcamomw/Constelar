import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/seron.dart';
import '../../../domain/sunny/movie.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../state/estrenos_providers.dart' show notOutYetProvider;
import '../../state/library_providers.dart' show todayProvider;
import '../../state/movie_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/metallic_text.dart';
import '../../widgets/glow.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/pressable.dart';
import '../../widgets/world_card.dart';
import 'movies/movie_visuals.dart';
import 'movies/tonight_sheet.dart';
import '../../state/live_watch.dart';
import '../../widgets/glass/glass_controls.dart';

/// Inicio's window onto Sunny's cinema: its numbers, the week's suns, the
/// latest movies, and a way in. What's under way has its own place below
/// (Viendo ahora).
class CineCard extends ConsumerWidget {
  const CineCard({super.key});

  /// What lights a day in the week: something seen, not merely kept.
  static const _seeing = {
    SeronSource.solenVista,
    SeronSource.solenRevista,
    SeronSource.solenEpisodios,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    // Kept up to date while it waits out of sight: the tap only shows it.
    final loaded = ref.watchLive(moviesProvider).value;
    final movies = loaded ?? const <Movie>[];
    final stats = ref.watchLive(movieStatsProvider);
    final today = ref.watch(todayProvider);
    final solen = ref.watchLive(solenEntriesProvider).value ?? const [];

    var lit = 0, weekSolen = 0;
    for (final e in solen) {
      final d = daysAgo(today, e.at);
      if (d < 0 || d >= worldWeek) continue;
      weekSolen += e.amount;
      if (_seeing.contains(e.source)) lit |= 1 << d;
    }
    for (final m in movies) {
      for (final v in m.viewings) {
        lit = lightDay(lit, today, v);
      }
    }

    final recent = [...movies]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    // For tonight: not one that isn't out yet.
    final notYet = ref.watchLive(notOutYetProvider) ?? const {};
    final toSee = [
      for (final m in movies)
        if (m.status == MovieStatus.porVer && !notYet.contains(m.id)) m,
    ];
    final full = loaded != null && movies.isNotEmpty;

    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.6,
      // With movies its last line is a text button, which brings its own
      // air below.
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        full ? AppSpacing.sm : AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sunny's name in its hammered copper, as Solen's above.
          MetallicText(
            '${l.sunnyTitle} · ${l.sunnyEpithet}'.toUpperCase(),
            size: AppFontSize.micro,
            label: true,
          ),
          const SizedBox(height: AppSpacing.md),
          // Still coming from the phone: its shape, not "empty".
          if (loaded == null) ...[
            const Center(child: LoadingBlock(width: 220, height: 54)),
            const SizedBox(height: AppSpacing.lg),
            const TextSkeleton(lines: 2),
          ] else if (movies.isEmpty)
            const _Empty()
          else ...[
            WorldNumbers(
              onTap: () => context.push('/cine'),
              numbers: [
                WorldNumber(
                  value: stats.seen.toDouble(),
                  label: l.movieStatSeen,
                  icon: Icons.wb_sunny_rounded,
                  color: SunnyColors.sol,
                ),
                WorldNumber(
                  value: stats.minutes / 60,
                  show: worldHours(context, stats.minutes / 60),
                  label: l.movieStatHours,
                  icon: Icons.schedule_rounded,
                  color: SunnyColors.alba,
                ),
                WorldNumber(
                  value: stats.toSee.toDouble(),
                  label: l.movieStatToSee,
                  icon: Icons.bookmark_rounded,
                  color: SunnyColors.lavanda,
                ),
              ],
            ),
            if (stats.topGenre != null) ...[
              const SizedBox(height: AppSpacing.sm),
              WorldNote(l.movieTopGenre(movieGenreName(l, stats.topGenre!))),
            ],
            const SizedBox(height: AppSpacing.xl),
            WorldHeading(
              l.thisWeek,
              trailing: weekSolen > 0
                  ? WorldTag(
                      l.cineWeekSolen(weekSolen),
                      icon: Icons.wb_sunny_rounded,
                      color: SunnyColors.sol,
                    )
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            WorldWeek(
              lit: lit,
              today: today,
              icon: Icons.wb_sunny_rounded,
              colors: const [SunnyColors.sol, SunnyColors.solDeep],
            ),
            if (lit == 0) ...[
              const SizedBox(height: AppSpacing.sm),
              WorldNote(l.cineWeekQuiet),
            ],
            const SizedBox(height: AppSpacing.xl),
            WorldHeading(l.cineRecent),
            const SizedBox(height: AppSpacing.md),
            WorldRecentRow(
              height: 120,
              count: recent.length.clamp(0, 10),
              itemBuilder: (context, i) {
                final m = recent[i];
                return Semantics(
                  button: true,
                  label: m.title,
                  excludeSemantics: true,
                  child: Pressable(
                    radius: AppRadius.chip,
                    onTap: () =>
                        context.push('/pelicula/${Uri.encodeComponent(m.id)}'),
                    child: MoviePoster(
                      url: MovieResult.image(m.poster, 'w185'),
                      title: m.title,
                      width: 80,
                      opacity: m.status == MovieStatus.abandonada ? 0.45 : 1,
                    ),
                  ),
                );
              },
            ),
            if (toSee.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: SunButton(
                  label: l.movieTonight,
                  icon: Icons.casino_rounded,
                  onPressed: () => showTonightSheet(context, toSee),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: SeeAll(
                label: l.navLibrary,
                color: SunnyColors.sol,
                onTap: () => context.go('/biblioteca'),
                tall: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      children: [
        GlowText(
          l.movieLibraryEmpty,
          textAlign: TextAlign.center,
          style: AppFonts.display(size: AppFontSize.headline),
          glow: SunnyColors.sol.withValues(alpha: 0.55),
          blur: 24,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l.sunnyWakingBody,
          textAlign: TextAlign.center,
          style: AppFonts.ui(
            size: AppFontSize.bodyLg,
            color: AppColors.lunaDim,
            height: 1.45,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SunButton(
          label: l.movieGoSearch,
          icon: Icons.travel_explore_rounded,
          onPressed: () => context.go('/buscar'),
        ),
      ],
    );
  }
}
