import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/stats/insights.dart' show Bar;
import '../../../../domain/sunny/cine_stats.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/library_providers.dart' show clockProvider;
import '../../../state/movie_providers.dart';
import '../../../state/seron_providers.dart';
import '../../../widgets/glass/glass.dart';
import '../../../widgets/glass/glass_controls.dart';
import '../../../widgets/stats/charts.dart';
import 'movie_visuals.dart';

/// Sunny's cinema, read as numbers. Only while someone looks: it reads
/// the whole Solen ledger.
final cineStatsProvider = Provider.autoDispose<CineStats>(
  (ref) => CineStats.of(
    ref.watch(moviesProvider).value ?? const [],
    ref.watch(solenEntriesProvider).value ?? const [],
    ref.watch(clockProvider)(),
  ),
);

/// The little the profile's card says: films seen and hours watched,
/// quiet unless those change.
final cineGlimpseProvider = Provider<({int seen, double hours, bool empty})>((
  ref,
) {
  var seen = 0, series = 0, episodes = 0, minutes = 0;
  for (final m in ref.watch(moviesProvider).value ?? const <Movie>[]) {
    minutes += m.minutesWatched;
    if (m.isSeries) episodes += m.episodesSeen;
    if (m.status.isSeen) m.isSeries ? series++ : seen++;
  }
  return (
    seen: seen,
    hours: minutes / 60,
    empty: seen == 0 && series == 0 && episodes == 0,
  );
});

class CineStatsScreen extends ConsumerWidget {
  const CineStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(cineStatsProvider);
    return Scaffold(
      backgroundColor: SunnyColors.ocaso,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // A low sun's glow behind the numbers.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -1.1),
                radius: 1.3,
                colors: [Color(0x55FF7A2F), Color(0x00FF7A2F)],
              ),
            ),
          ),
          if (s.isEmpty) const _Empty() else _Body(s: s),
          const TopScrim(color: SunnyColors.ocaso, firm: true),
          ScreenTopBar(title: context.l.cineStatsTitle),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.s});
  final CineStats s;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    var n = 0;
    // Only what the first screen shows: what's below is just there when it
    // scrolls in, with no wait of its own.
    Widget enter(Widget w) {
      final k = n++;
      if (k > 8) return w;
      return w
          .animate(delay: (60 * k).ms)
          .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
          .slideY(
            begin: 0.05,
            duration: AppMotion.slow,
            curve: AppMotion.enter,
          );
    }

    const gap = SizedBox(height: AppSpacing.md);
    final shown = [
      for (final st in MovieStatus.values)
        if (st != MovieStatus.viendo || (s.statuses[st] ?? 0) > 0) st,
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        MediaQuery.paddingOf(context).top + 72,
        AppSpacing.page,
        MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
      ),
      children: [
        enter(
          Text(
            l.cineStatsSubtitle,
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        enter(_Totals(s: s)),
        gap,
        enter(
          _Section(
            title: l.cineStatsByMonth,
            child: MonthColumns(
              bars: s.viewingsByMonth,
              count: l.cineStatsViewings,
              color: SunnyColors.sol,
            ),
          ),
        ),
        gap,
        if (s.minutesByGenre.isNotEmpty) ...[
          enter(
            _Section(
              title: l.cineStatsGenres,
              note: l.cineStatsGenresNote,
              child: HBarChart(
                bars: [
                  for (final b in s.minutesByGenre)
                    Bar(
                      b.label == CineStats.others
                          ? l.statsOthers
                          : movieGenreName(l, b.label),
                      b.value / 60,
                    ),
                ],
                format: formatHours,
                color: SunnyColors.solDeep,
                semanticsLabel: l.cineStatsGenres,
              ),
            ),
          ),
          gap,
        ],
        if (s.directors.isNotEmpty) ...[
          enter(
            _Section(
              title: l.cineStatsDirectors,
              child: HBarChart(
                bars: s.directors,
                format: (v) => '${v.round()}',
                color: SunnyColors.alba,
                semanticsLabel: l.cineStatsDirectorsA11y,
              ),
            ),
          ),
          gap,
        ],
        if (s.decades.length > 1) ...[
          enter(
            _Section(
              title: l.cineStatsDecades,
              child: HBarChart(
                bars: [
                  for (final b in s.decades)
                    Bar(l.cineStatsDecade(b.label), b.value),
                ],
                format: (v) => '${v.round()}',
                color: SunnyColors.sol,
                semanticsLabel: l.cineStatsDecadesA11y,
              ),
            ),
          ),
          gap,
        ],
        enter(
          _Section(
            title: l.cineStatsByStatus,
            child: HBarChart(
              bars: [
                for (final st in shown)
                  Bar(st.label(l), (s.statuses[st] ?? 0).toDouble()),
              ],
              format: (v) => '${v.round()}',
              colorOf: (k) => shown[k].color,
              leading: (k) =>
                  Icon(shown[k].icon, size: 16, color: shown[k].color),
              semanticsLabel: l.cineStatsByStatusA11y,
            ),
          ),
        ),
        gap,
        if (s.solenBySource.isNotEmpty) ...[
          enter(
            _Section(
              title: l.cineStatsSolen,
              child: HBarChart(
                bars: [
                  for (final (src, v) in s.solenBySource)
                    Bar(l.seronSource(src), v.toDouble()),
                ],
                format: (v) => formatSeron(v.round()),
                color: SunnyColors.corazon,
                semanticsLabel: l.cineStatsSolenA11y,
              ),
            ),
          ),
          gap,
        ],
        if (s.favorite != null) ...[
          enter(
            _Highlight(
              title: l.cineStatsFavorite,
              movie: s.favorite!,
              line: s.averageRating == null
                  ? null
                  : '${l.statsAverageRating}: '
                        '${NumberFormat('0.0', Intl.getCurrentLocale()).format(s.averageRating!)} / 5',
            ),
          ),
          gap,
        ],
        if (s.longest != null)
          enter(
            _Highlight(
              title: l.cineStatsLongest,
              movie: s.longest!,
              line: formatRuntime(l, s.longest!.runtime!),
            ),
          ),
      ],
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.s});
  final CineStats s;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final series = s.seriesFinished > 0 || s.episodesSeen > 0;
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.45,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            // By their tops: a name of two lines moved its number up.
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: StatTile(
                  value: '${s.moviesSeen}',
                  label: l.cineStatsMovies(s.moviesSeen),
                  icon: Icons.movie_rounded,
                  accent: SunnyColors.sol,
                ),
              ),
              Expanded(
                child: StatTile(
                  value: formatHours(s.hours),
                  label: l.cineStatsHours,
                  icon: Icons.schedule_rounded,
                  accent: SunnyColors.solDeep,
                ),
              ),
            ],
          ),
          if (series) ...[
            const SizedBox(height: AppSpacing.xl),
            Row(
              // By their tops: a name of two lines moved its number up.
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: StatTile(
                    value: '${s.episodesSeen}',
                    label: l.cineStatsEpisodes(s.episodesSeen),
                    icon: Icons.play_circle_rounded,
                    accent: SunnyColors.alba,
                  ),
                ),
                Expanded(
                  child: StatTile(
                    value: '${s.seriesFinished}',
                    label: l.cineStatsSeries(s.seriesFinished),
                    icon: Icons.live_tv_rounded,
                    accent: SunnyColors.corazon,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(
            l.cineStatsRewatches(s.rewatches),
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.note});
  final String title;
  final String? note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.12,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: AppFonts.label(color: SunnyColors.sol),
          ),
          if (note != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              note!,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

/// One work worth naming: the favorite, the longest.
class _Highlight extends StatelessWidget {
  const _Highlight({required this.title, required this.movie, this.line});
  final String title;
  final Movie movie;
  final String? line;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.2,
      padding: const EdgeInsets.all(AppSpacing.xl),
      onTap: () => context.push('/pelicula/${Uri.encodeComponent(movie.id)}'),
      child: Row(
        children: [
          MoviePoster(
            url: MovieResult.image(movie.poster, 'w185'),
            title: movie.title,
            width: 60,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: AppFonts.label(color: SunnyColors.sol),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  movie.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.titleLg,
                    weight: FontWeight.w600,
                  ),
                ),
                if (movie.rating != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: SunRow(rating: movie.rating!, size: 15),
                  ),
                if (line != null)
                  Text(line!, style: AppFonts.ui(color: AppColors.lunaDim)),
              ],
            ),
          ),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: GlassCard(
          tint: SunnyColors.sol,
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.insights_rounded,
                size: 44,
                color: SunnyColors.sol,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l.cineStatsEmpty,
                textAlign: TextAlign.center,
                style: AppFonts.display(size: AppFontSize.headline),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l.cineStatsEmptyBody,
                textAlign: TextAlign.center,
                style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
              ),
              const SizedBox(height: AppSpacing.xl),
              SunButton(
                label: l.movieGoSearch,
                icon: Icons.travel_explore_rounded,
                onPressed: () => context.go('/buscar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
