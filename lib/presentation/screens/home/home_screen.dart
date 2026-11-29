import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/activity.dart';
import '../../../domain/logic/library_query.dart';
import '../../navigation/app_shell.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../state/travesia_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/tsuki_moon.dart';
import '../../widgets/travesia/travesia_card.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';
import '../library/add_game_sheet.dart';
import '../../../l10n/l10n.dart';

/// Inicio: Tsuki drinking your Seron, what you're playing, a sleeping world
/// to wake, and your sky in numbers.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = MediaQuery.paddingOf(context).top;
    final stats = ref.watch(libraryStatsProvider);
    final playing = ref.watch(nowPlayingProvider);
    final sleeping = ref.watch(sleepingWorldProvider);
    var i = 0;
    Widget enter(Widget w) => w
        .animate(delay: (80 * i++).ms)
        .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
        .slideY(begin: 0.06, curve: AppMotion.enter, duration: AppMotion.slow);

    return ListView(
      padding: EdgeInsets.fromLTRB(AppSpacing.page, top + AppSpacing.lg, AppSpacing.page, navBarClearance(context)),
      children: [
        enter(const _Header()),
        const SizedBox(height: AppSpacing.sm),
        enter(const _SeronHero()),
        if (stats.total == 0) enter(const _FirstWorld()),
        if (stats.total > 0) enter(const _WeekTravesias()),
        if (playing != null) ...[
          enter(SectionLabel(context.l.homeNowPlaying)),
          enter(_NowPlaying(game: playing)),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (sleeping != null) ...[
          enter(SectionLabel(context.l.homeUnharvested)),
          enter(_SleepingWorld(game: sleeping, pending: stats.count(GameStatus.pendiente))),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (stats.total > 0) enter(_Stats(stats: stats)),
      ],
    );
  }
}

/// The streak, as a small flame: lit if today counts already, dim while
/// today can still keep it.
class StreakChip extends StatelessWidget {
  const StreakChip({super.key, required this.streak});
  final Streak streak;

  static const ember = Color(0xFFFF9A4D);

  @override
  Widget build(BuildContext context) {
    final c = streak.activeToday ? ember : ember.withValues(alpha: 0.55);
    return Tooltip(
      message: streak.activeToday ? context.l.streakActive(streak.current) : context.l.streakPending,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          color: c.withValues(alpha: 0.12),
          border: Border.all(color: c.withValues(alpha: 0.5)),
          boxShadow: [if (streak.activeToday) BoxShadow(color: ember.withValues(alpha: 0.35), blurRadius: 12)],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_fire_department_rounded, size: 14, color: c),
            const SizedBox(width: 3),
            Text('${streak.current}', style: AppFonts.ui(size: AppFontSize.caption, weight: FontWeight.w700, color: c)),
          ],
        ),
      ),
    );
  }
}

/// This week's Travesías, in a glance; opens them all.
class _WeekTravesias extends ConsumerWidget {
  const _WeekTravesias();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final week = ref.watch(liveTravesiasProvider).week;
    final progress = ref.watch(travesiaProgressProvider);
    if (week.isEmpty) return const SizedBox.shrink();
    final done = week.where((t) => t.isDone).length;
    final now = ref.watch(clockProvider)();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(
            context.l.homeWeekTravesias,
            trailing: GestureDetector(
              onTap: () => context.push('/travesias'),
              child: Text('$done / ${week.length} · ${context.l.timeLeft(week.first.end, now)}', style: AppFonts.label(color: AppColors.astral)),
            ),
          ),
          for (final t in week) ...[
            GestureDetector(
              onTap: () => context.push('/travesias'),
              child: TravesiaCard(travesia: t, progress: progress[t.id] ?? 0, compact: true),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

/// The pending game that has waited longest: the one to wake next.
final sleepingWorldProvider = Provider<Game?>((ref) {
  final pending = [
    for (final g in ref.watch(gamesProvider).value ?? const <Game>[])
      if (g.status == GameStatus.pendiente) g,
  ]..sort((a, b) => a.addedAt.compareTo(b.addedAt));
  return pending.firstOrNull;
});



class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(avatarUsurpadorProvider);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CONSTELAR', style: AppFonts.display(size: AppFontSize.titleLg, letterSpacing: 4)),
              const SizedBox(height: 2),
              Text(
                context.l.greetingLine(context.l.greeting(ref.watch(clockProvider)())),
                style: AppFonts.ui(color: AppColors.lunaDim),
              ),
            ],
          ),
        ),
        // The latest Usurpador earned.
        GestureDetector(
          onTap: () => context.go('/perfil'),
          child: latest != null
              ? UsurpadorAvatar(usurpador: latest)
              : Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [AppColors.nebulosa, AppColors.abismo]),
                    border: Border.all(color: AppColors.seron.withValues(alpha: 0.5)),
                    boxShadow: [BoxShadow(color: AppColors.seron.withValues(alpha: 0.25), blurRadius: 16)],
                  ),
                  alignment: Alignment.center,
                  child: Text('面', style: AppFonts.kanji(size: 20, color: AppColors.luna)),
                ),
        ),
      ],
    );
  }
}

class _SeronHero extends ConsumerWidget {
  const _SeronHero();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standing = ref.watch(seronStandingProvider);
    final streak = ref.watch(streakProvider);
    final playing = ref.watch(libraryStatsProvider).count(GameStatus.jugando);
    final next = standing.rank.next;
    return Column(
      children: [
        // The stream grows with the games you're playing.
        TsukiMoon(size: 150, flow: (0.25 + playing * 0.25).clamp(0.25, 1.0)),
        Transform.translate(
          offset: const Offset(0, -28),
          child: GlassCard(
            tint: AppColors.seron,
            glow: 0.6,
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xl),
            child: Column(
              children: [
                Text(context.l.seronGathered, style: AppFonts.label()),
                const SizedBox(height: AppSpacing.xs),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: standing.seron.toDouble()),
                  duration: AppMotion.slow * 2,
                  curve: AppMotion.enter,
                  builder: (context, v, _) => Text(
                    formatSeron(v.round()),
                    style: AppFonts.display(
                      size: AppFontSize.hero,
                      weight: FontWeight.w600,
                    ).copyWith(shadows: [Shadow(color: AppColors.seron.withValues(alpha: 0.6), blurRadius: 24)]),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                // Long ranks and languages share the line: the rank keeps its
                // place, what's left to the next one gives way.
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        context.l.rank(standing.rank),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.ui(size: AppFontSize.bodyLg, weight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(context.l.levelShort(standing.level), style: AppFonts.ui(color: AppColors.lunaFaint)),
                    const SizedBox(width: AppSpacing.sm),
                    if (streak.current > 0) ...[
                      StreakChip(streak: streak),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Expanded(
                      flex: 2,
                      child: next == null
                          ? const SizedBox.shrink()
                          : Text(
                              context.l.toNextRank(formatSeron(standing.toNext!), context.l.rank(next)),
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim),
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                GlowProgress(value: standing.progress),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FirstWorld extends StatelessWidget {
  const _FirstWorld();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: AppColors.astral,
      glow: 0.4,
      onTap: () => showAddGameSheet(context),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome_rounded, color: AppColors.astral),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l.firstWorldTitle,
                  style: AppFonts.ui(size: AppFontSize.title, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(context.l.firstWorldBody, style: AppFonts.ui(color: AppColors.lunaDim)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
        ],
      ),
    );
  }
}

class _NowPlaying extends StatelessWidget {
  const _NowPlaying({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context) {
    final sub = [
      if (game.genres.isNotEmpty) game.genres.first,
      if (game.hours > 0) formatHours(game.hours),
    ].join(' · ');
    return GlassCard(
      onTap: () => context.push('/juego/${game.id}'),
      child: Row(
        children: [
          GameCover(game: game, width: 64),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  game.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(size: AppFontSize.titleLg, weight: FontWeight.w600),
                ),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub, style: AppFonts.ui(color: AppColors.lunaDim)),
                ],
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(child: GlowProgress(value: game.progress / 100, height: 4)),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      '${game.progress} %',
                      style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.seron, weight: FontWeight.w600),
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

class _SleepingWorld extends StatelessWidget {
  const _SleepingWorld({required this.game, required this.pending});
  final Game game;
  final int pending;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: AppColors.astral,
      glow: 0.5,
      onTap: () => context.push('/juego/${game.id}'),
      child: Row(
        children: [
          GameCover(game: game, width: 48),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l.wakeTitle(game.title),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(size: AppFontSize.title, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  pending == 1
                      ? context.l.wakeOnly
                      : context.l.wakeLongest(pending),
                  style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim, height: 1.35),
                ),
              ],
            ),
          ),
          const Icon(Icons.nightlight_round, size: 20, color: AppColors.astral),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.stats});
  final LibraryStats stats;

  @override
  Widget build(BuildContext context) {
    Widget stat(String value, String label, Color color) => Expanded(
      child: GlassCard(
        onTap: () => context.go('/biblioteca'),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg, horizontal: AppSpacing.md),
        child: Column(
          children: [
            Text(
              value,
              style: AppFonts.display(size: AppFontSize.headline, color: color),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        stat('${stats.stars}', context.l.statStars, AppColors.terminado),
        const SizedBox(width: AppSpacing.md),
        stat('${stats.count(GameStatus.completo)}', context.l.statComplete, AppColors.completo),
        const SizedBox(width: AppSpacing.md),
        stat('${stats.count(GameStatus.pendiente)}', context.l.statUnharvested, AppColors.pendiente),
      ],
    );
  }
}
