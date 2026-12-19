import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/stats/insights.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/stats/charts.dart';
import '../../../l10n/l10n.dart';
import '../../../domain/logic/rating.dart';

/// The library, read as numbers. Opens with [Insights.seron] Seron. Only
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
          if (unlocked) const _Stats() else _Locked(seron: seron),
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
          const TopScrim(),
          Positioned(
            top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
            left: AppSpacing.page,
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: context.l.back,
              onTap: () => Navigator.maybePop(context),
            ),
          ),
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
    Widget enter(Widget w) => w
        .animate(delay: (60 * n++).ms)
        .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
        .slideY(begin: 0.05, duration: AppMotion.slow, curve: AppMotion.enter);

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
            context.l.statsTitle,
            style: AppFonts.display(size: AppFontSize.display),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        enter(
          Text(
            context.l.statsSubtitle,
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        enter(_Totals(i: i)),
        const SizedBox(height: AppSpacing.md),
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
                for (final s in GameStatus.values)
                  Bar(
                    context.l.statusPlural(s),
                    (i.statuses[s] ?? 0).toDouble(),
                  ),
              ],
              format: (v) => '${v.round()}',
              color: AppColors.seron,
              leading: (k) => Icon(
                GameStatus.values[k].icon,
                size: 16,
                color: GameStatus.values[k].color,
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
        if (i.longest != null)
          enter(_Longest(game: i.longest!, average: i.averageRating)),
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
                  value: '${(i.finishRate * 100).round()} %',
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

class _Longest extends StatelessWidget {
  const _Longest({required this.game, required this.average});
  final Game game;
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
                Text(
                  context.l.statsLongest.toUpperCase(),
                  style: AppFonts.label(),
                ),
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
                Text(
                  formatHours(game.hours),
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
                if (average != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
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

class _Locked extends StatelessWidget {
  const _Locked({required this.seron});
  final int seron;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: GlassCard(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.insights_rounded,
                size: 44,
                color: AppColors.lunaFaint,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                context.l.statsTitle,
                style: AppFonts.display(size: AppFontSize.headline),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                context.l.statsLockedBody,
                textAlign: TextAlign.center,
                style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l.yourSeron.toUpperCase(),
                      style: AppFonts.label(),
                    ),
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
            ],
          ),
        ),
      ),
    );
  }
}
