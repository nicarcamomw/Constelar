import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../metas/metas_card.dart';
import '../year/year_card.dart';
import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/logic/seron.dart';
import '../../../domain/lore/cronica.dart';
import '../../../domain/lore/cronica_sunny.dart';
import '../../../domain/progress/avatar_frame.dart';
import '../../../domain/travesias/travesia.dart';
import '../../../domain/stats/insights.dart';
import '../../../domain/usurpadores/requirement.dart';
import '../../../domain/repositories/seron_repository.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../navigation/app_shell.dart';
import '../../state/lore_providers.dart';
import '../../state/profile_news_providers.dart' show markProfileSeen;
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../state/movie_providers.dart';
import '../../widgets/bleed.dart';
import '../../widgets/ambiente/ambiente_scroll_memory.dart';
import '../../widgets/sky/sun_orbits.dart' show SunSkyThumbnail;
import '../../state/sky_providers.dart';
import '../../state/travesia_providers.dart';
import '../../widgets/sky/asobi_sky.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../../l10n/l10n.dart';
import '../stats/stats_screen.dart' show insightsGlimpseProvider;
import '../sunny/movies/cine_stats_screen.dart' show cineGlimpseProvider;
import '../sunny/ciclo_picker.dart' show CicloPicker;
import '../../widgets/metallic_text.dart';
import '../../widgets/usurpador/framed_avatar.dart';
import '../../widgets/usurpador/trophy_tile.dart';
import '../../widgets/pressable.dart';
import '../../../core/frame_log.dart';
import '../../widgets/frame_log_card.dart';

/// Perfil: your rank, your Usurpadores, your Seron and the sky of Asobi.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  /// Whether the first cards come in with a cascade: decided when Perfil
  /// is first built and kept. Built out of sight ahead of time, it's just
  /// there when it's seen.
  bool? _cascade;

  @override
  void initState() {
    super.initState();
    // Open: what it holds is no longer new (the dot on the avatar goes).
    // Not when only built ahead, out of sight (WarmUnderCover).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && TickerMode.valuesOf(context).enabled) {
        markProfileSeen(ref);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cascade = _cascade ??= TickerMode.getValuesNotifier(context)
        .value
        .enabled;
    final standing = ref.watch(seronStandingProvider);
    final stats = ref.watch(libraryStatsProvider);
    final earned = ref.watch(earnedByIdProvider);
    final faceless = ref.watch(avatarUsurpadorProvider) == null;
    final sunnyHere = AmbientScope.of(context) == Ambiente.sunny;
    final sky = ref.watch(monthSkyProvider);
    final monthStars = (sunnyHere ? sky.sunny : sky.tsuki).length;
    final progress = ref.watch(controllerProgressProvider);
    final ledger =
        ref.watch(lightEntriesProvider).value ?? const <SeronEntry>[];
    final unlocked = UsurpadorCatalog.all
        .where((u) => earned.containsKey(u.id))
        .length;
    // A short cascade for what the first screen shows. What's below the
    // fold is just there when it scrolls in: no animation starting on each
    // card as it arrives, mid-scroll.
    var i = 0;
    Widget enter(Widget w) {
      final k = i++;
      if (k > 7 || !cascade) return w;
      return w
          .animate(delay: (70 * k).ms)
          .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
          .slideY(
            begin: 0.05,
            duration: AppMotion.slow,
            curve: AppMotion.enter,
          );
    }

    // Who the Controller is and what they've earned; then their sky, their
    // numbers and how they show. One under the other, or side by side.
    final first = <Widget>[
      enter(
        GlassCard(
          tint: AppColors.seron,
          glow: 0.5,
          child: Row(
            children: [
              const FramedAvatar(size: 56, live: true),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l.controllerOfAsobi, style: AppFonts.label()),
                    const SizedBox(height: 2),
                    Text(
                      '${context.l.rank(standing.rank)} · ${context.l.levelShort(standing.level)}',
                      style: AppFonts.ui(
                        size: AppFontSize.titleLg,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatSeron(standing.seron)} Seron · ${context.l.starsCount(stats.stars)}',
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    GlowProgress(value: standing.levelProgress, height: 4),
                    // At the top there's no next one.
                    if (!standing.atTop) ...[
                      const SizedBox(height: 4),
                      Text(
                        context.l.toNextLevel(
                          formatSeron(standing.toNextLevel),
                          standing.level + 1,
                        ),
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaFaint,
                        ),
                      ),
                    ],
                    // What the stars around the avatar are.
                    if (monthStars > 0) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 13,
                            color: AmbientPalette.of(context).accent,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              (sunnyHere
                                  ? context.l.avatarSkySeen
                                  : context.l.avatarSkyWorlds)(
                                DateFormat.MMMM(Intl.getCurrentLocale())
                                    .format(ref.watch(todayProvider)),
                                monthStars,
                              ),
                              style: AppFonts.ui(
                                size: AppFontSize.caption,
                                color: AppColors.lunaDim,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    // Only here, never on Inicio: what the 面 waits for.
                    if (faceless) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        context.l.avatarNoFace,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaDim,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      // Only in a measuring build: first, to find it at once.
      if (FrameLog.enabled) ...[
        const SectionLabel('Medición'),
        const FrameLogCard(),
        const SizedBox(height: AppSpacing.xl),
      ],
      enter(const _SolenCard()),
      enter(const YearCard()),
      enter(
        MetasCard(
          ambiente: sunnyHere ? Ambiente.sunny : Ambiente.tsuki,
          always: true,
        ),
      ),
      const SizedBox(height: AppSpacing.xl),
      enter(
        SectionLabel(
          context.l.usurpadoresTrophies,
          trailing: SeeAll(
            label:
                '$unlocked / ${UsurpadorCatalog.all.length} · ${context.l.seeAll}',
            color: AmbientPalette.of(context).accent,
            onTap: () => context.push('/usurpadores'),
          ),
        ),
      ),
      enter(_TrophyRow(earned: earned, progress: progress)),
      const SizedBox(height: AppSpacing.xl),
      enter(SectionLabel(context.l.cronicaTitle)),
      // Each ambiente's own half first.
      enter(sunnyHere ? const _ParedCard() : const _VitralesCard()),
      const SizedBox(height: AppSpacing.md),
      enter(sunnyHere ? const _VitralesCard() : const _ParedCard()),
      const SizedBox(height: AppSpacing.md),
      enter(
        _TranscendCard(
          level: standing.level,
          sunnyLevel: ref.watch(solenStandingProvider).level,
        ),
      ),
      if (ledger.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xl),
        enter(SectionLabel(context.l.lightLedger)),
        enter(_Ledger(entries: ledger.take(6).toList())),
      ],
    ];
    final second = <Widget>[
      // Each ambiente its own sky.
      if (sunnyHere) ...[
        enter(SectionLabel(context.l.sunSky)),
        enter(const _SunSkyCard()),
      ] else ...[
        enter(SectionLabel(context.l.skyOfAsobi)),
        enter(_SkyCard(stars: stats.stars)),
      ],
      const SizedBox(height: AppSpacing.xl),
      enter(SectionLabel(context.l.statsTitle)),
      enter(const _StatsCard()),
      const SizedBox(height: AppSpacing.md),
      enter(const _CineStatsCard()),
      const SizedBox(height: AppSpacing.xl),
      // Which sun Sunny shows: one of the Ciclos it has opened.
      enter(SectionLabel(context.l.cicloSection)),
      enter(const CicloPicker()),
      const SizedBox(height: AppSpacing.xl),
      enter(SectionLabel(context.l.frameLabel)),
      enter(const _FramePicker()),
    ];

    // Each ambiente's Perfil kept where it was left. Opened from the avatar
    // on Inicio: the way back there beside its name.
    return AmbienteScrollMemory(
      child: TabTopPage(
        title: context.l.navProfile,
        actions: [
          GlassIconButton(
            icon: Icons.settings_rounded,
            tooltip: context.l.settingsTitle,
            onTap: () => context.go('/inicio/perfil/ajustes'),
          ),
        ],
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            TabTopPage.topOf(context),
            AppSpacing.page,
            navBarClearance(context),
          ),
          children: twoColumns(context)
              ? [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: first,
                        ),
                      ),
                      const SizedBox(width: columnGap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: second,
                        ),
                      ),
                    ],
                  ),
                ]
              : [...first, const SizedBox(height: AppSpacing.xl), ...second],
        ),
      ),
    );
  }
}

/// The door to the stats: a glimpse when open, the Seron they ask for when not.
class _StatsCard extends ConsumerWidget {
  const _StatsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seron = ref.watch(seronTotalProvider);
    final open = Insights.unlockedAt(seron);
    final i = ref.watch(insightsGlimpseProvider);
    // Nothing played yet: what they'll tell, not zeros.
    final some = i.hours > 0 || i.finishRate > 0;
    return GlassCard(
      tint: open ? AppColors.astral : null,
      glow: open ? 0.35 : 0,
      onTap: () => context.push('/estadisticas'),
      child: Row(
        children: [
          Icon(
            Icons.insights_rounded,
            color: open ? AppColors.astral : AppColors.lunaFaint,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l.statsCardOpen,
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  open || some
                      ? context.l.statsCardGlimpse(
                          formatHours(i.hours),
                          (i.finishRate * 100).round(),
                        )
                      : context.l.statsCardLocked,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
                if (!open) ...[
                  const SizedBox(height: AppSpacing.sm),
                  GlowProgress(value: seron / Insights.seron, height: 4),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    context.l.statsOpensWith(formatSeron(Insights.seron)),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
        ],
      ),
    );
  }
}

/// Sunny's own level beside Tsuki's: the Solen of what the Controller
/// watches. A tap opens the cinema in numbers.
class _SolenCard extends ConsumerWidget {
  const _SolenCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final s = ref.watch(solenStandingProvider);
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.4,
      onTap: () => context.push('/cine'),
      child: Row(
        children: [
          const SizedBox(
            width: 56,
            child: Icon(
              Icons.wb_sunny_rounded,
              size: 34,
              color: SunnyColors.sol,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MetallicText(
                  '${l.sunnyTitle} · ${l.sunnyEpithet}'.toUpperCase(),
                  size: AppFontSize.micro,
                  label: true,
                  align: TextAlign.start,
                ),
                const SizedBox(height: 2),
                Text(
                  l.solenLevelLine(s.level, formatSeron(s.seron)),
                  style: AppFonts.ui(
                    size: AppFontSize.titleLg,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GlowProgress(
                  value: s.levelProgress,
                  color: SunnyColors.sol,
                  height: 4,
                ),
                if (!s.atTop) ...[
                  const SizedBox(height: 4),
                  Text(
                    l.solenToNext(formatSeron(s.toNextLevel), s.level + 1),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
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

/// The door to Sunny's cinema in numbers.
class _CineStatsCard extends ConsumerWidget {
  const _CineStatsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final c = ref.watch(cineGlimpseProvider);
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.25,
      onTap: () => context.push('/cine'),
      child: Row(
        children: [
          const Icon(Icons.movie_filter_rounded, color: SunnyColors.sol),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.cineStatsTitle,
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  c.empty
                      ? l.cineStatsEmpty
                      : '${c.seen} ${l.cineStatsMovies(c.seen)} · '
                            '${formatHours(c.hours)}',
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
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

/// A glimpse of the trophy case: the ones earned (latest first), then the
/// closest to being revealed. The whole case is a tap away.
class _TrophyRow extends StatelessWidget {
  const _TrophyRow({required this.earned, required this.progress});
  final Map<String, EarnedTrophy> earned;
  final ControllerProgress? progress;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final mine = [
      for (final u in UsurpadorCatalog.all)
        if (earned.containsKey(u.id)) u,
    ]..sort((a, b) => earned[b.id]!.earnedAt.compareTo(earned[a.id]!.earnedAt));
    final next = [
      for (final u in UsurpadorCatalog.all)
        if (!earned.containsKey(u.id)) u,
    ]..sort((a, b) => p == null ? 0 : b.progress(p).compareTo(a.progress(p)));
    // The items alone don't learn of a new language: read it here.
    final l = context.l;
    final shown = [...mine, ...next].take(8).toList();
    return Bleed(
      height: 236,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        // The next screenful built ahead: its covers are on their way before
        // the row is swiped to them, sharp as they come into sight.
        scrollCacheExtent: const ScrollCacheExtent.viewport(1),
        padding: Bleed.padding,
        itemCount: shown.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, i) {
          if (i == shown.length) {
            return SizedBox(
              width: 120,
              child: GlassCard(
                onTap: () => context.push('/usurpadores'),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.grid_view_rounded,
                      color: AppColors.astral,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(l.seeAll, style: AppFonts.ui(weight: FontWeight.w600)),
                    Text(
                      '${UsurpadorCatalog.all.length}',
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaFaint,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          final u = shown[i];
          return SizedBox(
            width: 140,
            child: TrophyTile(
              usurpador: u,
              unlocked: earned.containsKey(u.id),
              progress: p == null ? 0 : u.progress(p),
              compact: true,
            ),
          );
        },
      ),
    );
  }
}

/// The road to the last level in both worlds, where a Controller transcends.
class _TranscendCard extends StatelessWidget {
  const _TranscendCard({required this.level, required this.sunnyLevel});

  /// Tsuki's level (Seron) and Sunny's (Solen).
  final int level;
  final int sunnyLevel;

  @override
  Widget build(BuildContext context) {
    final open =
        level >= Cronica.finalLevel && sunnyLevel >= Cronica.finalLevel;
    double part(int l) => (l / Cronica.finalLevel).clamp(0.0, 1.0);
    return GlassCard(
      tint: open ? AppColors.astral : null,
      glow: open ? 0.45 : 0,
      onTap: () => context.push('/trascender'),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            color: open ? AppColors.astral : AppColors.lunaFaint,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l.transcendTitle,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  open
                      ? context.l.transcendCardOpen
                      : context.l.transcendCardLocked,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GlowProgress(
                  value: part(level),
                  color: AppColors.astral,
                  height: 4,
                ),
                const SizedBox(height: 4),
                GlowProgress(
                  value: part(sunnyLevel),
                  color: SunnyColors.sol,
                  height: 4,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Tsuki ${context.l.levelShort(level)} · '
                  'Sunny ${context.l.levelShort(sunnyLevel)}',
                  style: AppFonts.ui(
                    size: AppFontSize.micro,
                    color: AppColors.lunaFaint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
        ],
      ),
    );
  }
}

/// Tsuki's half of the Crónica: Sora's vitrales.
class _VitralesCard extends ConsumerWidget {
  const _VitralesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = Cronica.openAt(ref.watch(seronStandingProvider).level);
    return _CronicaCard(
      chapters: Cronica.chapters,
      open: open,
      icon: Icons.auto_stories_rounded,
      color: AppColors.astral,
      path: '/cronica',
      place: 'Tsuki',
      progress: context.l.cronicaProgress(open, Cronica.chapters.length),
    );
  }
}

/// Sunny's half: the white wall.
class _ParedCard extends ConsumerWidget {
  const _ParedCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = CronicaSunny.openAt(ref.watch(solenStandingProvider).level);
    return _CronicaCard(
      chapters: CronicaSunny.chapters,
      open: open,
      icon: Icons.wb_sunny_rounded,
      color: SunnyColors.sol,
      path: '/pared',
      place: context.l.paredTitle,
      progress: context.l.paredProgress(open, CronicaSunny.chapters.length),
    );
  }
}

/// Where the Controller is in one half of the Crónica, and the way in.
class _CronicaCard extends ConsumerWidget {
  const _CronicaCard({
    required this.chapters,
    required this.open,
    required this.icon,
    required this.color,
    required this.path,
    required this.place,
    required this.progress,
  });

  final List<CronicaChapter> chapters;

  /// How many are lit; the first always is.
  final int open;
  final IconData icon;
  final Color color;
  final String path;

  /// Where it's told, and how much of it is lit, in words.
  final String place, progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = chapters[open - 1];
    return GlassCard(
      tint: color,
      glow: 0.25,
      onTap: () => context.push(path),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(place.toUpperCase(), style: AppFonts.label(color: color)),
                const SizedBox(height: 2),
                Text(
                  '${context.l.tomoLabel(latest.tomo.numeral)} · ${loreOf(context, ref).chapter(latest).title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  progress,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GlowProgress(
                  value: open / chapters.length,
                  color: color,
                  height: 4,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
        ],
      ),
    );
  }
}

/// The frames, one per rank: the ones opened can be worn.
class _FramePicker extends ConsumerWidget {
  const _FramePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final worn = ref.watch(avatarFrameProvider);
    final rank = ref.watch(seronStandingProvider).rank;
    // Read here, not in each item: the items alone don't learn of a new
    // language, and kept the names of the old one.
    final l = context.l;
    return Bleed(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        // The next screenful built ahead: its covers are on their way before
        // the row is swiped to them, sharp as they come into sight.
        scrollCacheExtent: const ScrollCacheExtent.viewport(1),
        padding: Bleed.padding,
        itemCount: AvatarFrame.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, i) {
          final f = AvatarFrame.values[i];
          final open = f.unlockedBy(rank);
          return Semantics(
            button: open,
            selected: f == worn,
            label: l.frame(f),
            child: Pressable(
              radius: AppRadius.card,
              onTap: open ? () => ref.read(frameActionsProvider).wear(f) : null,
              child: AnimatedContainer(
                duration: AppMotion.fast,
                width: 84,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.card - 6),
                  color: f == worn
                      ? f.color.withValues(alpha: 0.12)
                      : const Color(0x0DBFD6FF),
                  border: Border.all(
                    color: f == worn
                        ? f.color.withValues(alpha: 0.6)
                        : const Color(0x1FBFD6FF),
                  ),
                ),
                child: Column(
                  children: [
                    Opacity(
                      opacity: open ? 1 : 0.35,
                      child: FramedAvatar(size: 36, frame: f),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      open ? l.frame(f) : l.rank(f.rank),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        weight: f == worn ? FontWeight.w700 : FontWeight.w500,
                        color: open ? AppColors.luna : AppColors.lunaFaint,
                      ),
                    ),
                    if (!open)
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 11,
                        color: AppColors.lunaFaint,
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A window onto Sunny's sky; opens it whole.
class _SunSkyCard extends ConsumerWidget {
  const _SunSkyCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final map = ref.watch(sunMapProvider);
    final orbits = map.orbits.where((o) => o.lit > 0).length;
    return GlassCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push('/cielo-sunny'),
      child: Column(
        children: [
          SizedBox(
            height: 170,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.card),
              ),
              child: SunSkyThumbnail(map: map),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    map.isDark
                        ? l.sunDark
                        : l.sunCardBody(
                            l.sunEmbers(map.lit),
                            l.sunOrbits(orbits),
                          ),
                    style: AppFonts.ui(color: AppColors.lunaDim, height: 1.35),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(Icons.chevron_right_rounded, color: SunnyColors.sol),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A window onto the sky of Asobi; opens it whole.
class _SkyCard extends ConsumerWidget {
  const _SkyCard({required this.stars});
  final int stars;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final map = ref.watch(skyMapProvider);
    final constellations = map.constellations.where((c) => c.lit > 0).length;
    return GlassCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push('/cielo'),
      child: Column(
        children: [
          SizedBox(
            height: 170,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.card),
              ),
              child: SkyThumbnail(map: map),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    map.isDark
                        ? context.l.skyCardDark
                        : context.l.starsInConstellations(
                            context.l.starsCount(map.lit),
                            context.l.constellationsCount(constellations),
                          ),
                    style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.open_in_full_rounded,
                  size: 18,
                  color: AppColors.astral,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The latest lines of the ledger: where the Seron came from.
class _Ledger extends ConsumerWidget {
  const _Ledger({required this.entries});
  final List<SeronEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final travesias = {
      for (final t in ref.watch(travesiasProvider).value ?? const <Travesia>[])
        t.id: t,
    };
    Travesia? travesiaById(String id) => travesias[id];
    return GlassCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        children: [
          for (final (i, e) in entries.indexed) ...[
            if (i > 0) Container(height: 1, color: const Color(0x12BFD6FF)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: Text(
                      '+${formatSeron(e.amount)}',
                      style: AppFonts.ui(
                        color: switch (e.source) {
                          SeronSource.completo => AppColors.completo,
                          final s when s.isSolen => SunnyColors.sol,
                          _ => AppColors.seron,
                        },
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      context.l.ledgerLine(e, travesias: travesiaById),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    formatDay(e.at),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
