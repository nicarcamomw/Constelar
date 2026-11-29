import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import '../home/home_screen.dart' show formatSeron;

/// The library, read as numbers. Opens with [Insights.seron] Seron.
final insightsProvider = Provider<Insights>((ref) => Insights.of(
      ref.watch(gamesProvider).value ?? const [],
      ref.watch(seronEntriesProvider).value ?? const [],
      ref.watch(clockProvider)(),
    ));

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seron = ref.watch(seronTotalProvider);
    final media = MediaQuery.of(context);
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
            height: media.padding.top + 76,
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
          Positioned(
            top: media.padding.top + AppSpacing.sm,
            left: AppSpacing.page,
            child: GlassIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Volver', onTap: () => Navigator.maybePop(context)),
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
    final media = MediaQuery.of(context);
    var n = 0;
    Widget enter(Widget w) => w
        .animate(delay: (60 * n++).ms)
        .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
        .slideY(begin: 0.05, duration: AppMotion.slow, curve: AppMotion.enter);

    return ListView(
      padding: EdgeInsets.fromLTRB(AppSpacing.page, media.padding.top + 72, AppSpacing.page, media.padding.bottom + AppSpacing.xxl),
      children: [
        enter(Text('Estadísticas', style: AppFonts.display(size: AppFontSize.display))),
        const SizedBox(height: AppSpacing.xs),
        enter(Text('Tus mundos, en números', style: AppFonts.ui(color: AppColors.lunaDim))),
        const SizedBox(height: AppSpacing.xl),
        enter(_Totals(i: i)),
        const SizedBox(height: AppSpacing.md),
        enter(_Section(
          title: 'Estrellas por mes',
          child: MonthColumns(bars: i.starsByMonth, unit: ('estrella', 'estrellas')),
        )),
        const SizedBox(height: AppSpacing.md),
        if (i.hoursByGenre.isNotEmpty) ...[
          enter(_Section(
            title: 'Horas por constelación',
            note: 'Un mundo suma en cada uno de sus géneros.',
            child: HBarChart(
              bars: i.hoursByGenre,
              format: formatHours,
              color: AppColors.astral,
              semanticsLabel: 'Horas por género',
            ),
          )),
          const SizedBox(height: AppSpacing.md),
        ],
        enter(_Section(
          title: 'Tus mundos por estado',
          child: HBarChart(
            bars: [for (final s in GameStatus.values) Bar(s.plural, (i.statuses[s] ?? 0).toDouble())],
            format: (v) => '${v.round()}',
            color: AppColors.seron,
            leading: (k) => Icon(GameStatus.values[k].icon, size: 16, color: GameStatus.values[k].color),
            semanticsLabel: 'Mundos por estado',
          ),
        )),
        const SizedBox(height: AppSpacing.md),
        if (i.platforms.isNotEmpty) ...[
          enter(_Section(
            title: 'Dónde los cruzas',
            child: HBarChart(
              bars: i.platforms,
              format: (v) => '${v.round()}',
              color: AppColors.seron,
              semanticsLabel: 'Mundos por plataforma',
            ),
          )),
          const SizedBox(height: AppSpacing.md),
        ],
        if (i.seronBySource.isNotEmpty) ...[
          enter(_Section(
            title: 'De dónde viene tu Seron',
            child: HBarChart(
              bars: [for (final (s, v) in i.seronBySource) Bar(s.label, v.toDouble())],
              format: (v) => formatSeron(v.round()),
              color: AppColors.seron,
              semanticsLabel: 'Seron por fuente',
            ),
          )),
          const SizedBox(height: AppSpacing.md),
        ],
        if (i.longest != null) enter(_Longest(game: i.longest!, average: i.averageRating)),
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
              Expanded(child: StatTile(value: '${i.worlds}', label: i.worlds == 1 ? 'mundo' : 'mundos', icon: Icons.public_rounded)),
              Expanded(
                child: StatTile(
                  value: '${i.stars}',
                  label: i.stars == 1 ? 'estrella' : 'estrellas',
                  icon: Icons.star_rounded,
                  accent: AppColors.terminado,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(child: StatTile(value: formatHours(i.hours), label: 'en total', icon: Icons.schedule_rounded, accent: AppColors.astral)),
              Expanded(
                child: StatTile(
                  value: '${(i.finishRate * 100).round()} %',
                  label: 'de lo que empiezas, lo terminas',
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
            Text(note!, style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint)),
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
                Text('EL MUNDO MÁS LARGO', style: AppFonts.label()),
                const SizedBox(height: AppSpacing.xs),
                Text(game.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppFonts.ui(size: AppFontSize.titleLg, weight: FontWeight.w600)),
                Text(formatHours(game.hours), style: AppFonts.ui(color: AppColors.lunaDim)),
                if (average != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Text('Tu nota promedio ', style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint)),
                      RatingStars(rating: average!.round(), size: 13),
                      Text('  ${average!.toStringAsFixed(1).replaceAll('.', ',')}',
                          style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim)),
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
              const Icon(Icons.insights_rounded, size: 44, color: AppColors.lunaFaint),
              const SizedBox(height: AppSpacing.lg),
              Text('Estadísticas', style: AppFonts.display(size: AppFontSize.headline)),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Tus mundos leídos en números: horas por constelación, estrellas por mes y de dónde viene tu Seron.',
                textAlign: TextAlign.center,
                style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(child: Text('TU SERON', style: AppFonts.label())),
                  Text('${formatSeron(seron)} / ${formatSeron(Insights.seron)}', style: AppFonts.ui(color: AppColors.seron, weight: FontWeight.w600)),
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
