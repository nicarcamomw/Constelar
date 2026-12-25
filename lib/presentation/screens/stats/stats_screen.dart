import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/seron.dart' show SeronRules;
import '../../../domain/logic/time_left.dart';
import '../../../domain/stats/insights.dart';
import '../../state/worlds_providers.dart';
import '../../widgets/pressable.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/stats/charts.dart';
import '../../../l10n/l10n.dart';
import '../../../domain/logic/rating.dart';

/// The library, read as numbers. Opens whole with [Insights.seron] Seron
/// (before, a preview). Only
/// while someone looks: it reads the whole Seron ledger.
final insightsProvider = Provider.autoDispose<Insights>(
  (ref) => Insights.of(
    ref.watch(gamesProvider).value ?? const [],
    ref.watch(seronEntriesProvider).value ?? const [],
    ref.watch(clockProvider)(),
  ),
);

/// The little the profile's card says: hours, and how many begun were
/// finished. No ledger, no sorting, and quiet unless those change.
final insightsGlimpseProvider = Provider<({double hours, double finishRate})>((
  ref,
) {
  var hours = 0.0;
  var stars = 0, started = 0;
  for (final g in ref.watch(gamesProvider).value ?? const <Game>[]) {
    hours += g.hours;
    if (g.status != GameStatus.pendiente) started++;
    if (g.status == GameStatus.terminado || g.status == GameStatus.completo) {
      stars++;
    }
  }
  return (hours: hours, finishRate: started == 0 ? 0 : stars / started);
});

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seron = ref.watch(seronTotalProvider);
    final unlocked = Insights.unlockedAt(seron);
    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 31),
          if (unlocked) const _Stats() else _Preview(seron: seron),
          // Content fades out under the back button instead of crowding it.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top + 76,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.vacio, Color(0x0004060D)],
                    stops: [0.55, 1],
                  ),
                ),
              ),
            ),
          ),
          const TopScrim(firm: true),
          ScreenTopBar(title: context.l.statsTitle),
        ],
      ),
    );
  }
}

class _Stats extends ConsumerWidget {
  const _Stats();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(insightsProvider);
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
            context.l.statsSubtitle,
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        enter(_Totals(i: i)),
        const SizedBox(height: AppSpacing.md),
        enter(const _Ahead()),
        enter(
          _Section(
            title: context.l.statsStarsByMonth,
            child: MonthColumns(
              bars: i.starsByMonth,
              count: context.l.starsCount,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (i.hoursByGenre.isNotEmpty) ...[
          enter(
            _Section(
              title: context.l.statsHoursByConstellation,
              note: context.l.statsHoursNote,
              child: HBarChart(
                bars: [
                  for (final b in i.hoursByGenre)
                    Bar(context.l.statsLabel(b.label), b.value),
                ],
                format: formatHours,
                color: AppColors.astral,
                semanticsLabel: context.l.statsHoursByGenreA11y,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        enter(
          _Section(
            title: context.l.statsByStatus,
            child: HBarChart(
              bars: [
                for (final s in kStatusOrder)
                  Bar(
                    context.l.statusPlural(s),
                    (i.statuses[s] ?? 0).toDouble(),
                  ),
              ],
              format: (v) => '${v.round()}',
              colorOf: (k) => kStatusOrder[k].color,
              leading: (k) => Icon(
                kStatusOrder[k].icon,
                size: 16,
                color: kStatusOrder[k].color,
              ),
              semanticsLabel: context.l.statsByStatusA11y,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (i.platforms.isNotEmpty) ...[
          enter(
            _Section(
              title: context.l.statsPlatforms,
              child: HBarChart(
                bars: [
                  for (final b in i.platforms)
                    Bar(context.l.statsLabel(b.label), b.value),
                ],
                format: (v) => '${v.round()}',
                color: AppColors.seron,
                semanticsLabel: context.l.statsPlatformsA11y,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (i.seronBySource.isNotEmpty) ...[
          enter(
            _Section(
              title: context.l.statsSeronSources,
              child: HBarChart(
                bars: [
                  for (final (s, v) in i.seronBySource)
                    Bar(context.l.seronSource(s), v.toDouble()),
                ],
                format: (v) => formatSeron(v.round()),
                color: AppColors.seron,
                semanticsLabel: context.l.statsSeronSourcesA11y,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (i.favorite case final fav?) ...[
          enter(
            _Highlight(
              title: context.l.statsFavorite,
              game: fav,
              line: Row(
                children: [
                  RatingStars(rating: Rating.of(fav.rating!), size: 14),
                  // Also the longest: one card says both.
                  if (fav.id == i.longest?.id)
                    Text(
                      '  ·  ${formatHours(fav.hours)}',
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                ],
              ),
              average: i.averageRating,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (i.longest case final long? when long.id != i.favorite?.id)
          enter(
            _Highlight(
              title: context.l.statsLongest,
              game: long,
              line: Text(
                formatHours(long.hours),
                style: AppFonts.ui(color: AppColors.lunaDim),
              ),
              average: i.favorite == null ? i.averageRating : null,
            ),
          ),
      ],
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.i});
  final Insights i;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: AppColors.seron,
      glow: 0.4,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Row(
            // By their tops: a name of two lines moved its number up.
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: StatTile(
                  value: '${i.worlds}',
                  label: context.l.statsWorldsLabel(i.worlds),
                  icon: Icons.public_rounded,
                ),
              ),
              Expanded(
                child: StatTile(
                  value: '${i.stars}',
                  label: context.l.statsStarsLabel(i.stars),
                  icon: Icons.star_rounded,
                  accent: AppColors.terminado,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            // By their tops: a name of two lines moved its number up.
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: StatTile(
                  value: formatHours(i.hours),
                  label: context.l.statsInTotal,
                  icon: Icons.schedule_rounded,
                  accent: AppColors.astral,
                ),
              ),
              Expanded(
                child: StatTile(
                  value: formatPercent((i.finishRate * 100).round()),
                  label: context.l.statsFinishRate,
                  icon: Icons.flag_rounded,
                  accent: AppColors.completo,
                ),
              ),
            ],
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
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(), style: AppFonts.label()),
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

/// One world picked out: the longest, the favorite.
class _Highlight extends StatelessWidget {
  const _Highlight({
    required this.title,
    required this.game,
    required this.line,
    this.average,
  });
  final String title;
  final Game game;
  final Widget line;
  final double? average;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      onTap: () => context.push('/juego/${game.id}'),
      child: Row(
        children: [
          GameCover(game: game, width: 60),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title.toUpperCase(), style: AppFonts.label()),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  game.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.titleLg,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                line,
                if (average != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${context.l.statsAverageRating} ',
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaFaint,
                        ),
                      ),
                      RatingStars(rating: Rating.of(average!), size: 13),
                      Text(
                        '  ${NumberFormat('0.0', Intl.getCurrentLocale()).format(average!)}',
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaDim,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What awaits: the hours left of every story under way and waiting, by
/// IGDB's times, and the shortest world waiting. Nothing until they're in.
class _Ahead extends ConsumerWidget {
  const _Ahead();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final times = ref.watch(libraryTimesProvider).value;
    if (times == null || times.isEmpty) return const SizedBox.shrink();
    final ahead = aheadOf(ref.watch(gamesProvider).value ?? const [], times);
    if (ahead.worlds == 0) return const SizedBox.shrink();
    final l = context.l;
    final shortest = ahead.shortest;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.hourglass_bottom_rounded,
                  size: 15,
                  color: AppColors.astral,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Text(l.statsAheadTitle.toUpperCase(), style: AppFonts.label()),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '~${formatHours(ahead.hours)}',
              style: AppFonts.display(size: AppFontSize.display)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            Text(
              l.statsAheadBody(ahead.worlds),
              style: AppFonts.ui(color: AppColors.lunaDim),
            ),
            if (shortest != null && ahead.worlds > 1) ...[
              const Divider(height: AppSpacing.xl, color: Color(0x1ABFD6FF)),
              Pressable(
                radius: 12,
                onTap: () => context.push('/juego/${shortest.id}'),
                child: Row(
                  children: [
                    GameCover(game: shortest, width: 36),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.statsAheadShortest,
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: AppColors.lunaFaint,
                            ),
                          ),
                          Text(
                            shortest.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.ui(weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '~${formatHours(ahead.shortestHours!)}',
                      style: AppFonts.ui(
                        weight: FontWeight.w600,
                        color: AppColors.astral,
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.lunaFaint,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Before they open: what's yours already told, its totals and the stars by
/// month, and under them what the rest will tell and how far it is.
class _Preview extends ConsumerWidget {
  const _Preview({required this.seron});
  final int seron;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final i = ref.watch(insightsProvider);
    final locked = _Locked(seron: seron, empty: i.worlds == 0);
    final top = MediaQuery.paddingOf(context).top + 72;
    final bottom = MediaQuery.paddingOf(context).bottom + AppSpacing.xxl;
    // Nothing kept: no row of zeros.
    if (i.worlds == 0) {
      return Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            top,
            AppSpacing.page,
            bottom,
          ),
          child: ref.watch(gamesProvider).hasValue
              ? locked
              : const SizedBox.shrink(),
        ),
      );
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        top,
        AppSpacing.page,
        bottom,
      ),
      children: [
        Text(l.statsSubtitle, style: AppFonts.ui(color: AppColors.lunaDim)),
        const SizedBox(height: AppSpacing.xl),
        _Totals(i: i),
        const SizedBox(height: AppSpacing.md),
        if (i.stars > 0) ...[
          _Section(
            title: l.statsStarsByMonth,
            child: MonthColumns(bars: i.starsByMonth, count: l.starsCount),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        locked,
      ],
    );
  }
}

/// What opens with [Insights.seron] Seron, and what's left to get there.
class _Locked extends StatelessWidget {
  const _Locked({required this.seron, required this.empty});
  final int seron;

  /// Nothing in the library: the first step is to add a world.
  final bool empty;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final left = Insights.seron - seron;
    Widget opens(IconData icon, String name) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.astral),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(name, style: AppFonts.ui())),
          const Icon(
            Icons.lock_outline_rounded,
            size: 16,
            color: AppColors.lunaFaint,
          ),
        ],
      ),
    );
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.statsUnlockTitle(formatSeron(Insights.seron)),
            style: AppFonts.display(size: AppFontSize.titleLg),
          ),
          const SizedBox(height: AppSpacing.xs),
          opens(Icons.insights_rounded, l.statsHoursByConstellation),
          opens(Icons.donut_small_rounded, l.statsByStatus),
          opens(Icons.devices_rounded, l.statsPlatforms),
          opens(Icons.water_drop_rounded, l.statsSeronSources),
          opens(Icons.favorite_rounded, l.statsFavorite),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text(l.yourSeron.toUpperCase(), style: AppFonts.label()),
              ),
              Text(
                '${formatSeron(seron)} / ${formatSeron(Insights.seron)}',
                style: AppFonts.ui(
                  color: AppColors.seron,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          GlowProgress(value: seron / Insights.seron),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.statsUnlockLeft(
              formatSeron(left),
              formatHours((left / SeronRules.perHour).ceilToDouble()),
            ),
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaDim,
            ),
          ),
          if (empty) ...[
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: SeronButton(
                label: l.addFirstGame,
                icon: Icons.add_rounded,
                onPressed: () => context.go('/buscar'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
