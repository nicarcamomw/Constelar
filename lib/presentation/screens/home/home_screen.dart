import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/glow.dart';
import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/library_query.dart';
import '../../navigation/app_shell.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../state/travesia_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/ambiente/ambiente_switch.dart';
import '../../widgets/ambiente/arrival_flash.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/racha/racha_chip.dart';
import '../../widgets/sky/tsuki_moon.dart';
import '../../widgets/sky/sky_constellations.dart';
import '../../widgets/travesia/travesia_card.dart';
import '../sunny/sunny_views.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/usurpador/framed_avatar.dart';
import '../../widgets/pressable.dart';

/// Inicio: the switch between Tsuki and Sunny, then the ambiente's own:
/// in Tsuki, the moon drinking your Seron, what you're playing, a sleeping
/// world to wake and your sky in numbers; in Sunny, the sun.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// Inicio has made its entrance this launch.
  static bool _entered = false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = MediaQuery.paddingOf(context).top;
    final sunny = AmbientScope.of(context) == Ambiente.sunny;
    final stats = ref.watch(libraryStatsProvider);
    final loaded = ref.watch(gamesProvider.select((g) => g.hasValue));
    final playing = ref.watch(nowPlayingProvider);
    final sleeping = ref.watch(sleepingWorldProvider);
    // The entrance plays once a launch: later rebuilds (a game added, the
    // stats moving) don't fade glass in again, which costs a blur a frame.
    final first = !_entered;
    if (first) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _entered = true);
    }
    var i = 0;
    Widget enter(Widget w, {bool always = false}) {
      if (!first && !always) return w;
      // Quick and close together: Inicio should feel there at once.
      return w
          .animate(delay: (30 * i++).ms)
          .fadeIn(duration: AppMotion.fast, curve: AppMotion.enter)
          .slideY(
            begin: 0.03,
            curve: AppMotion.enter,
            duration: AppMotion.fast,
          );
    }

    // Holding the sky (anywhere a card doesn't take the touch) draws a
    // real constellation there.
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onLongPressStart: (d) {
        HapticFeedback.lightImpact();
        SkyConstellations.show(d.globalPosition);
      },
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          top + AppSpacing.lg,
          AppSpacing.page,
          navBarClearance(context),
        ),
        children: [
          enter(const _Header()),
          const SizedBox(height: AppSpacing.lg),
          enter(const Center(child: AmbienteSwitch())),
          if (sunny) ...[
            // Keyed: switching ambientes plays its entrance again.
            KeyedSubtree(
              key: const ValueKey('sunny'),
              child: enter(const SunnyHero(), always: true),
            ),
          ] else ...[
            KeyedSubtree(
              key: const ValueKey('tsuki'),
              child: enter(const _SeronHero(), always: true),
            ),
            // Still coming from the phone: the cards' shape, not "empty".
            if (!loaded)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.lg),
                child: LoadingBlock(height: 96, radius: AppRadius.card),
              )
            else if (stats.total == 0)
              enter(const _FirstWorld()),
            if (stats.total > 0) enter(const _WeekTravesias()),
            if (playing != null) ...[
              enter(SectionLabel(context.l.homeNowPlaying)),
              enter(_NowPlaying(game: playing)),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (sleeping != null) ...[
              enter(SectionLabel(context.l.homeUnharvested)),
              enter(
                _SleepingWorld(
                  game: sleeping,
                  pending: stats.count(GameStatus.pendiente),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (stats.total > 0) enter(_Stats(stats: stats)),
          ],
        ],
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
            trailing: Pressable(
              radius: 8,
              onTap: () => context.push('/travesias'),
              child: Text(
                '$done / ${week.length} · ${context.l.timeLeft(week.first.end, now)}',
                style: AppFonts.label(color: AppColors.astral),
              ),
            ),
          ),
          for (final t in week) ...[
            Pressable(
              radius: AppRadius.card,
              onTap: () => context.push('/travesias'),
              child: TravesiaCard(
                travesia: t,
                progress: progress[t.id] ?? 0,
                compact: true,
              ),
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

/// Inicio's top: the name of the world, the greeting of the hour, the
/// streak and the Controller's face (to Perfil).
class _Header extends ConsumerStatefulWidget {
  const _Header();

  @override
  ConsumerState<_Header> createState() => _HeaderState();
}

class _HeaderState extends ConsumerState<_Header> {
  // Back from the background (where timers sleep with the phone): the
  // hour is looked at again at once, so the greeting and the streak's day
  // are right from the first frame back.
  late final _life = AppLifecycleListener(
    onResume: () => ref.read(hourTurnProvider.notifier).check(),
  );

  @override
  void initState() {
    super.initState();
    _life;
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const avatar = FramedAvatar.header * 1.42;
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _Wordmark(),
              SizedBox(height: AppSpacing.xs),
              _Greeting(),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        const RachaChip(),
        const SizedBox(width: AppSpacing.xs),
        // The Usurpador the Controller wears (chosen, or the latest earned).
        // In the frame their rank opened.
        Semantics(
          button: true,
          label: context.l.navProfile,
          excludeSemantics: true,
          child: Pressable(
            radius: avatar / 2,
            onTap: () => context.go('/perfil'),
            child: const FramedAvatar(size: FramedAvatar.header),
          ),
        ),
      ],
    );
  }
}

/// "CONSTELAR", lit from moonlight into the ambiente's own light (Seron in
/// Tsuki, the sun in Sunny). The gradient is the letters' own paint: no
/// layer, nothing redrawn while the sky moves behind.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  /// About as wide as the word at its size, for the gradient to cross it.
  static const _span = Rect.fromLTWH(0, 0, 190, 20);

  @override
  Widget build(BuildContext context) {
    final accent = AmbientPalette.of(context).accent;
    final light = Color.lerp(AppColors.luna, accent, 0.75)!;
    return Semantics(
      header: true,
      child: Text(
        'CONSTELAR',
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.fade,
        style: AppFonts.display(
          size: AppFontSize.titleLg + 1,
          letterSpacing: 5.4,
          foreground: Paint()
            ..shader = LinearGradient(
              colors: [AppColors.luna, AppColors.luna, light],
              stops: const [0, 0.35, 1],
            ).createShader(_span),
          shadows: [
            Shadow(color: accent.withValues(alpha: 0.35), blurRadius: 14),
          ],
        ),
      ),
    );
  }
}

/// "Buenas noches, Controlador": the hour's own small light, the greeting
/// soft and the name bright. It turns over on its own at 5, 12 and 20,
/// fading from one to the next.
class _Greeting extends ConsumerWidget {
  const _Greeting();

  static IconData _iconAt(int hour) => switch (hour) {
    >= 5 && < 12 => Icons.wb_twilight_rounded,
    >= 12 && < 20 => Icons.wb_sunny_rounded,
    _ => Icons.nightlight_round,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    // Rebuilt when an hour turn comes, not on a timer of its own.
    ref.watch(hourTurnProvider);
    final now = ref.watch(clockProvider)();
    final accent = AmbientPalette.of(context).accent;
    final greeting = l.greeting(now);
    final line = l.greetingLine(greeting);
    // The name is what follows the greeting (", Controlador",
    // "、コントローラー"): bright, its punctuation soft.
    final at = line.indexOf(greeting);
    final before = at < 0 ? '' : line.substring(0, at);
    final after = at < 0 ? line : line.substring(at + greeting.length);
    final name = after.replaceFirst(RegExp(r'^[\s,、，]+'), '');
    final soft = AppFonts.ui(color: AppColors.lunaDim);
    return AnimatedSwitcher(
      duration: AppMotion.slow,
      switchInCurve: AppMotion.enter,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, ?current],
      ),
      child: Text.rich(
        key: ValueKey(greeting),
        TextSpan(
          style: soft,
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Icon(_iconAt(now.hour), size: 15, color: accent),
              ),
            ),
            if (at >= 0) TextSpan(text: '$before$greeting'),
            TextSpan(text: after.substring(0, after.length - name.length)),
            TextSpan(
              text: name,
              style: AppFonts.ui(weight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeronHero extends ConsumerWidget {
  const _SeronHero();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standing = ref.watch(seronStandingProvider);
    final playing = ref.watch(libraryStatsProvider).count(GameStatus.jugando);
    final next = standing.rank.next;
    return Column(
      children: [
        // The stream grows with the games you're playing.
        // Lights up as she arrives with the switch to Tsuki.
        ArrivalFlash(
          color: AppColors.seron,
          radius: 75,
          child: TsukiMoon(
            size: 150,
            flow: (0.25 + playing * 0.25).clamp(0.25, 1.0),
            interactive: true,
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -28),
          child: GlassCard(
            tint: AppColors.seron,
            glow: 0.6,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              children: [
                Text(context.l.seronGathered, style: AppFonts.label()),
                const SizedBox(height: AppSpacing.xs),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: standing.seron.toDouble()),
                  duration: AppMotion.slow * 2,
                  curve: AppMotion.enter,
                  builder: (context, v, _) => GlowText(
                    formatSeron(v.round()),
                    style: AppFonts.display(
                      size: AppFontSize.hero,
                      weight: FontWeight.w600,
                    ),
                    glow: AppColors.seron.withValues(alpha: 0.6),
                    blur: 24,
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
                        style: AppFonts.ui(
                          size: AppFontSize.bodyLg,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      context.l.levelShort(standing.level),
                      style: AppFonts.ui(color: AppColors.lunaFaint),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: next == null
                          ? const SizedBox.shrink()
                          : Text(
                              context.l.toNextRank(
                                formatSeron(standing.toNext!),
                                context.l.rank(next),
                              ),
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.ui(
                                size: AppFontSize.caption,
                                color: AppColors.lunaDim,
                              ),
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
      onTap: () => context.go('/buscar'),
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
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l.firstWorldBody,
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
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
                  style: AppFonts.ui(
                    size: AppFontSize.titleLg,
                    weight: FontWeight.w600,
                  ),
                ),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub, style: AppFonts.ui(color: AppColors.lunaDim)),
                ],
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: GlowProgress(
                        value: game.progress / 100,
                        height: 4,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      '${game.progress} %',
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.seron,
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
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  pending == 1
                      ? context.l.wakeOnly
                      : context.l.wakeLongest(pending),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                    height: 1.35,
                  ),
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
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.lg,
          horizontal: AppSpacing.md,
        ),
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
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaDim,
              ),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        stat('${stats.stars}', context.l.statStars, AppColors.terminado),
        const SizedBox(width: AppSpacing.md),
        stat(
          '${stats.count(GameStatus.completo)}',
          context.l.statComplete,
          AppColors.completo,
        ),
        const SizedBox(width: AppSpacing.md),
        stat(
          '${stats.count(GameStatus.pendiente)}',
          context.l.statUnharvested,
          AppColors.pendiente,
        ),
      ],
    );
  }
}
