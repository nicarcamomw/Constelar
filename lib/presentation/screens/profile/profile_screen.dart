import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../year/year_and_metas.dart';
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
import '../../widgets/even_row.dart';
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
    final standing = ref.watch(seronStandingProvider);
    final stats = ref.watch(libraryStatsProvider);
    final earned = ref.watch(earnedByIdProvider);
    final sunnyHere = AmbientScope.of(context) == Ambiente.sunny;
    final progress = ref.watch(controllerProgressProvider);
    final ledger =
        ref.watch(lightEntriesProvider).value ?? const <SeronEntry>[];
    final unlocked = UsurpadorCatalog.all
        .where((u) => earned.containsKey(u.id))
        .length;
    // Who the Controller is and what they've earned; then their sky, their
    // numbers and how they show. One under the other, or side by side.
    final first = <Widget>[
      _Controller(stars: stats.stars),
      // Only in a measuring build: first, to find it at once.
      if (FrameLog.enabled) ...[
        const SizedBox(height: AppSpacing.md),
        const SectionLabel('Medición'),
        const FrameLogCard(),
      ],
      YearAndMetas(
        ambiente: sunnyHere ? Ambiente.sunny : Ambiente.tsuki,
        always: true,
      ),
      const SizedBox(height: AppSpacing.xl),
      SectionLabel(
        context.l.usurpadoresTrophies,
        trailing: SeeAll(
          label:
              '$unlocked / ${UsurpadorCatalog.all.length} · ${context.l.seeAll}',
          color: AmbientPalette.of(context).accent,
          onTap: () => context.push('/usurpadores'),
        ),
      ),
      _TrophyRow(earned: earned, progress: progress),
      const SizedBox(height: AppSpacing.xl),
      SectionLabel(context.l.cronicaTitle),
      _CronicaDoors(
        sunnyFirst: sunnyHere,
        level: standing.level,
        sunnyLevel: ref.watch(solenStandingProvider).level,
      ),
    ];
    final second = <Widget>[
      // Each ambiente its own sky.
      if (sunnyHere) ...[
        SectionLabel(context.l.sunSky),
        const _SunSkyCard(),
      ] else ...[
        SectionLabel(context.l.skyOfAsobi),
        _SkyCard(stars: stats.stars),
      ],
      const SizedBox(height: AppSpacing.xl),
      SectionLabel(context.l.statsTitle),
      _Numbers(sunnyFirst: sunnyHere),
      const SizedBox(height: AppSpacing.xl),
      if (ledger.isNotEmpty) ...[
        SectionLabel(context.l.lightLedger),
        _Ledger(entries: ledger),
        const SizedBox(height: AppSpacing.xl),
      ],
      SectionLabel(context.l.frameLabel),
      const _FramePicker(),
      const SizedBox(height: AppSpacing.xl),
      // Which sun Sunny shows: one of the Ciclos it has opened.
      SectionLabel(context.l.cicloSection),
      const CicloPicker(),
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

/// Who the Controller is, and how far along in each world: the one shown
/// first.
class _Controller extends ConsumerWidget {
  const _Controller({required this.stars});
  final int stars;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final standing = ref.watch(seronStandingProvider);
    final sunnyHere = AmbientScope.of(context) == Ambiente.sunny;
    final sky = ref.watch(monthSkyProvider);
    final monthStars = (sunnyHere ? sky.sunny : sky.tsuki).length;
    final levels = [
      _WorldLevel(standing: standing, sunny: false),
      _WorldLevel(standing: ref.watch(solenStandingProvider), sunny: true),
    ];
    return GlassCard(
      tint: AmbientPalette.of(context).accent,
      glow: 0.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const FramedAvatar(size: 64, live: true),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.controllerOfAsobi, style: AppFonts.label()),
                    const SizedBox(height: 2),
                    Text(
                      l.rank(standing.rank),
                      style: AppFonts.ui(
                        size: AppFontSize.headline,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l.starsCount(stars),
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
                    (sunnyHere ? l.avatarSkySeen : l.avatarSkyWorlds)(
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
          if (ref.watch(avatarUsurpadorProvider) == null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l.avatarNoFace,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaDim,
              ),
            ),
          ],
          for (final level in sunnyHere ? levels.reversed : levels) ...[
            const SizedBox(height: AppSpacing.lg),
            level,
          ],
        ],
      ),
    );
  }
}

/// A world's level: its light so far, and what the next one asks.
class _WorldLevel extends StatelessWidget {
  const _WorldLevel({required this.standing, required this.sunny});
  final SeronStanding standing;
  final bool sunny;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final color = sunny ? SunnyColors.sol : AppColors.seron;
    final light = formatSeron(standing.seron);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              sunny ? Icons.wb_sunny_rounded : Icons.nightlight_round,
              size: 16,
              color: color,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                '${sunny ? l.sunnyTitle : 'Tsuki'} · '
                '${l.levelShort(standing.level)}',
                style: AppFonts.ui(
                  size: AppFontSize.bodyLg,
                  weight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '$light ${sunny ? 'Solen' : 'Seron'}',
              style: AppFonts.ui(
                size: AppFontSize.caption,
                weight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        GlowProgress(value: standing.levelProgress, color: color, height: 4),
        // At the top there's no next one.
        if (!standing.atTop) ...[
          const SizedBox(height: 4),
          Text(
            l.toNextLevel(
              formatSeron(standing.toNextLevel),
              standing.level + 1,
            ),
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
      ],
    );
  }
}

/// The doors to both worlds in numbers, the one shown first: side by side,
/// or one under the other with big letters.
class _Numbers extends ConsumerWidget {
  const _Numbers({required this.sunnyFirst});
  final bool sunnyFirst;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final tile = MediaQuery.textScalerOf(context).scale(10) <= 12;
    final seron = ref.watch(seronTotalProvider);
    final open = Insights.unlockedAt(seron);
    final i = ref.watch(insightsGlimpseProvider);
    final c = ref.watch(cineGlimpseProvider);
    final doors = [
      _NumbersDoor(
        icon: Icons.insights_rounded,
        color: AppColors.astral,
        title: l.statsCardOpen,
        // Nothing played yet: what they'll tell, not zeros.
        body: open || i.hours > 0 || i.finishRate > 0
            ? l.statsCardGlimpse(
                formatHours(i.hours),
                (i.finishRate * 100).round(),
              )
            : l.statsCardLocked,
        path: '/estadisticas',
        tile: tile,
        // The Seron they ask for.
        opening: open
            ? null
            : (
                seron / Insights.seron,
                l.statsOpensWith(formatSeron(Insights.seron)),
              ),
      ),
      _NumbersDoor(
        icon: Icons.movie_filter_rounded,
        color: SunnyColors.sol,
        title: l.cineStatsTitle,
        body: c.empty
            ? l.cineStatsEmpty
            : '${c.seen} ${l.cineStatsMovies(c.seen)} · '
                  '${formatHours(c.hours)}',
        path: '/cine',
        tile: tile,
      ),
    ];
    final inOrder = sunnyFirst ? doors.reversed.toList() : doors;
    return tile
        ? EvenRow(gap: AppSpacing.sm, children: inOrder)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              inOrder.first,
              const SizedBox(height: AppSpacing.md),
              inOrder.last,
            ],
          );
  }
}

class _NumbersDoor extends StatelessWidget {
  const _NumbersDoor({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.path,
    required this.tile,
    this.opening,
  });

  final IconData icon;
  final Color color;
  final String title, body, path;

  /// In half a line.
  final bool tile;

  /// Not whole yet: how near it is (0..1), and what it asks.
  final (double, String)? opening;

  @override
  Widget build(BuildContext context) => GlassCard(
    tint: opening == null ? color : null,
    glow: opening == null ? 0.3 : 0,
    padding: EdgeInsets.all(tile ? AppSpacing.md : AppSpacing.lg),
    onTap: () => context.push(path),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: opening == null ? color : AppColors.lunaFaint),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                title,
                style: AppFonts.ui(
                  size: AppFontSize.bodyLg,
                  weight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          body,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            color: AppColors.lunaDim,
            height: 1.35,
          ),
        ),
        if (opening case (final value, final asks)?) ...[
          const SizedBox(height: AppSpacing.sm),
          GlowProgress(value: value, height: 4),
          const SizedBox(height: AppSpacing.xs),
          Text(
            asks,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
      ],
    ),
  );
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

/// Both halves of the Crónica and the road beyond them, in one card: the
/// world shown first, then the other, then Trascendencia.
class _CronicaDoors extends StatelessWidget {
  const _CronicaDoors({
    required this.sunnyFirst,
    required this.level,
    required this.sunnyLevel,
  });

  final bool sunnyFirst;

  /// Tsuki's level (Seron) and Sunny's (Solen).
  final int level, sunnyLevel;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final vitrales = Cronica.openAt(level);
    final pared = CronicaSunny.openAt(sunnyLevel);
    final halves = [
      _CronicaLine(
        chapters: Cronica.chapters,
        open: vitrales,
        icon: Icons.auto_stories_rounded,
        color: AppColors.astral,
        path: '/cronica',
        place: 'Tsuki',
        progress: l.cronicaProgress(vitrales, Cronica.chapters.length),
      ),
      _CronicaLine(
        chapters: CronicaSunny.chapters,
        open: pared,
        icon: Icons.wb_sunny_rounded,
        color: SunnyColors.sol,
        path: '/pared',
        place: l.paredTitle,
        progress: l.paredProgress(pared, CronicaSunny.chapters.length),
      ),
    ];
    final beyond =
        level >= Cronica.finalLevel && sunnyLevel >= Cronica.finalLevel;
    return GlassCard(
      tint: beyond ? AppColors.astral : null,
      glow: beyond ? 0.45 : 0,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final half in sunnyFirst ? halves.reversed : halves) ...[
            half,
            const _Between(),
          ],
          _DoorLine(
            icon: Icons.auto_awesome_rounded,
            color: beyond ? AppColors.astral : AppColors.lunaFaint,
            path: '/trascender',
            children: [
              Text(
                l.transcendTitle,
                style: AppFonts.ui(
                  size: AppFontSize.bodyLg,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                beyond ? l.transcendCardOpen : l.transcendCardLocked,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaDim,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The thin line between two doors of a card.
class _Between extends StatelessWidget {
  const _Between();

  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    margin: const EdgeInsets.only(
      left: AppSpacing.lg + _DoorLine.mark + AppSpacing.md,
      right: AppSpacing.lg,
    ),
    color: AppColors.luna.withValues(alpha: 0.07),
  );
}

/// One of the doors of a card.
class _DoorLine extends StatelessWidget {
  const _DoorLine({
    required this.icon,
    required this.color,
    required this.path,
    required this.children,
  });

  static const mark = 32.0;

  final IconData icon;
  final Color color;
  final String path;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Pressable(
      radius: AppRadius.card,
      onTap: () => context.push(path),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: mark,
              height: mark,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.14),
                border: Border.all(color: color.withValues(alpha: 0.4)),
              ),
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
          ],
        ),
      ),
    ),
  );
}

/// Where the Controller is in one half of the Crónica, and the way in.
class _CronicaLine extends ConsumerWidget {
  const _CronicaLine({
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
    return _DoorLine(
      icon: icon,
      color: color,
      path: path,
      children: [
        Text(place.toUpperCase(), style: AppFonts.label(color: color)),
        const SizedBox(height: 2),
        Text(
          '${context.l.tomoLabel(latest.tomo.numeral)} · ${loreOf(context, ref).chapter(latest).title}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.ui(size: AppFontSize.bodyLg, weight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: progress,
          excludeSemantics: true,
          child: LabeledProgress(
            bar: GlowProgress(
              value: open / chapters.length,
              color: color,
              height: 4,
            ),
            label: '$open / ${chapters.length}',
            style: AppFonts.ui(
              size: AppFontSize.caption,
              weight: FontWeight.w600,
              color: AppColors.lunaFaint,
            ),
          ),
        ),
      ],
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
    final world = AmbientScope.of(context);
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
          // Gold in Sunny, as it's drawn there.
          final color = f.colorIn(world);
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
                      ? color.withValues(alpha: 0.12)
                      : const Color(0x0DBFD6FF),
                  border: Border.all(
                    color: f == worn
                        ? color.withValues(alpha: 0.6)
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

/// The latest lines of the ledger, where the light came from: a few, and
/// some more if asked.
class _Ledger extends ConsumerStatefulWidget {
  const _Ledger({required this.entries});
  final List<SeronEntry> entries;

  @override
  ConsumerState<_Ledger> createState() => _LedgerState();
}

class _LedgerState extends ConsumerState<_Ledger> {
  static const _few = 3, _more = 15;
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries.take(_open ? _more : _few);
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
                      maxLines: 2,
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
          if (!_open && widget.entries.length > _few)
            TextButton(
              onPressed: () => setState(() => _open = true),
              child: Text(
                context.l.seeMore,
                style: AppFonts.ui(
                  weight: FontWeight.w600,
                  color: AmbientPalette.of(context).accent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
