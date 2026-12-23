import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../sunny/movies/my_streamers.dart' show MyStreamersPicker;
import '../year/year_card.dart';
import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/logic/seron.dart';
import '../../../domain/lore/cronica.dart';
import '../../../domain/progress/avatar_frame.dart';
import '../../../domain/travesias/travesia.dart';
import '../../../domain/stats/insights.dart';
import '../../../domain/usurpadores/requirement.dart';
import '../../../domain/repositories/seron_repository.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../navigation/app_shell.dart';
import '../../state/profile_news_providers.dart' show markProfileSeen;
import '../../state/spoiler_providers.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../state/avisos_providers.dart';
import '../../state/week_providers.dart';
import '../../state/movie_providers.dart';
import '../../state/search_providers.dart'
    show searchConsolesProvider, setSearchConsoles;
import '../../state/language_providers.dart';
import '../../state/motion_providers.dart';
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
import '../../widgets/import/letterboxd_card.dart';
import '../../widgets/import/respaldo_card.dart';
import '../../widgets/usurpador/framed_avatar.dart';
import '../../widgets/usurpador/trophy_tile.dart';
import 'account_card.dart';
import '../../widgets/pressable.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) markProfileSeen(ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cascade = _cascade ??= TickerMode.getValuesNotifier(context)
        .value
        .enabled;
    final standing = ref.watch(seronStandingProvider);
    final stats = ref.watch(libraryStatsProvider);
    final top = MediaQuery.paddingOf(context).top;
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

    // Each ambiente's Perfil kept where it was left.
    return AmbienteScrollMemory(
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          top + AppSpacing.lg,
          AppSpacing.page,
          navBarClearance(context),
        ),
        children: [
          // Opened from the avatar on Inicio: back there beside its name.
          enter(
            Row(
              children: [
                GlassIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: context.l.back,
                  onTap: () => context.pop(),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      context.l.navProfile,
                      style: AppFonts.display(size: AppFontSize.display),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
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
                        Text(
                          context.l.controllerOfAsobi,
                          style: AppFonts.label(),
                        ),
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
          enter(const _SolenCard()),
          enter(const YearCard()),
          const SizedBox(height: AppSpacing.xl),
          enter(
            SectionLabel(
              context.l.usurpadoresTrophies,
              trailing: Pressable(
                radius: 8,
                onTap: () => context.push('/usurpadores'),
                child: Text(
                  '$unlocked / ${UsurpadorCatalog.all.length} · ${context.l.seeAll}',
                  style: AppFonts.label(color: AppColors.astral),
                ),
              ),
            ),
          ),
          enter(_TrophyRow(earned: earned, progress: progress)),
          const SizedBox(height: AppSpacing.xl),
          enter(SectionLabel(context.l.cronicaTitle)),
          enter(_CronicaCard(level: standing.level)),
          const SizedBox(height: AppSpacing.md),
          enter(
            _TranscendCard(
              level: standing.level,
              sunnyLevel: ref.watch(solenStandingProvider).level,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          enter(const AccountSection()),
          if (ledger.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            enter(SectionLabel(context.l.lightLedger)),
            enter(_Ledger(entries: ledger.take(6).toList())),
          ],
          const SizedBox(height: AppSpacing.xl),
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
          enter(SectionLabel(context.l.importSection)),
          enter(const LetterboxdCard()),
          const SizedBox(height: AppSpacing.xl),
          enter(SectionLabel(context.l.respaldoSection)),
          enter(const RespaldoCard()),
          const SizedBox(height: AppSpacing.xl),
          // Which sun Sunny shows: one of the Ciclos it has opened.
          enter(SectionLabel(context.l.cicloSection)),
          enter(const CicloPicker()),
          const SizedBox(height: AppSpacing.xl),
          enter(SectionLabel(context.l.frameLabel)),
          enter(const _FramePicker()),
          const SizedBox(height: AppSpacing.xl),
          enter(SectionLabel(context.l.language)),
          enter(const _LanguagePicker()),
          const SizedBox(height: AppSpacing.xl),
          enter(SectionLabel(context.l.motionSection)),
          enter(const _MotionCard()),
          const SizedBox(height: AppSpacing.xl),
          enter(SectionLabel(context.l.spoilersSection)),
          enter(const _SpoilersCard()),
          const SizedBox(height: AppSpacing.xl),
          enter(SectionLabel(context.l.avisosSection)),
          enter(const _AvisosCard()),
          const SizedBox(height: AppSpacing.sm),
          enter(const _WeekNoticeCard()),
          const SizedBox(height: AppSpacing.xl),
          enter(SectionLabel(context.l.myStreamersTitle)),
          enter(const _MyStreamersCard()),
          const SizedBox(height: AppSpacing.xl),
          enter(SectionLabel(context.l.searchSettingsTitle)),
          enter(const _SearchSettingsCard()),
          const SizedBox(height: AppSpacing.xl),
          enter(const _AboutCard()),
          const SizedBox(height: AppSpacing.xl),
          // Tsuki and Sunny wear real NASA pictures: their credit goes with them.
          Text(
            context.l.celestialCredits,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.lunaFaint),
          ),
        ],
      ),
    );
  }
}

/// The door to Acerca de: privacy, credits and version.
class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) => GlassCard(
    onTap: () => context.push('/acerca'),
    child: Row(
      children: [
        const Icon(Icons.info_outline_rounded, color: AppColors.lunaDim),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l.aboutTitle,
                style: AppFonts.ui(
                  size: AppFontSize.bodyLg,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                context.l.aboutCard,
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

/// The door to the stats: a glimpse when open, the Seron they ask for when not.
class _StatsCard extends ConsumerWidget {
  const _StatsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seron = ref.watch(seronTotalProvider);
    final open = Insights.unlockedAt(seron);
    final i = open ? ref.watch(insightsGlimpseProvider) : null;
    return GlassCard(
      tint: open ? AppColors.astral : null,
      glow: open ? 0.35 : 0,
      onTap: () => context.push('/estadisticas'),
      child: Row(
        children: [
          Icon(
            open ? Icons.insights_rounded : Icons.lock_outline_rounded,
            color: open ? AppColors.astral : AppColors.lunaFaint,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  open
                      ? context.l.statsCardOpen
                      : context.l.statsOpensWith(formatSeron(Insights.seron)),
                  style: AppFonts.ui(
                    size: AppFontSize.bodyLg,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  open
                      ? context.l.statsCardGlimpse(
                          formatHours(i!.hours),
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
                const SizedBox(height: 4),
                Text(
                  l.solenToNext(formatSeron(s.toNextLevel), s.level + 1),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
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
    return SizedBox(
      height: 236,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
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

/// Where the Controller is in the Crónica, and the way in.
/// The road to Nv. 100 in both worlds, where a Controller transcends.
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
                  'Tsuki Nv. $level · Sunny Nv. $sunnyLevel',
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

class _CronicaCard extends StatelessWidget {
  const _CronicaCard({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    final open = Cronica.openAt(level);
    final latest = open == 0 ? null : Cronica.chapters[open - 1];
    return GlassCard(
      tint: AppColors.astral,
      glow: 0.25,
      onTap: () => context.push('/cronica'),
      child: Row(
        children: [
          const Icon(Icons.auto_stories_rounded, color: AppColors.astral),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  latest == null
                      ? context.l.cronicaTitle
                      : '${context.l.tomoLabel(latest.tomo.numeral)} · ${latest.chapter.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l.cronicaProgress(open, Cronica.chapters.length),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GlowProgress(
                  value: open / Cronica.chapters.length,
                  color: AppColors.astral,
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
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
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

/// Phone notices (releases, the streak): on or off.
class _AvisosCard extends ConsumerWidget {
  const _AvisosCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final on = ref.watch(avisosEnabledProvider);
    final accent = AmbientPalette.of(context).accent;
    Future<void> toggle(bool next) async {
      final ok = await ref.read(avisosSchedulerProvider).setEnabled(next);
      if (next && !ok && context.mounted) {
        showGlassSnack(
          context,
          l.avisosDenied,
          icon: Icons.notifications_off_outlined,
          trouble: true,
        );
      }
    }

    return MergeSemantics(
      child: GlassCard(
        onTap: () => toggle(!on),
        child: Row(
          children: [
            Icon(
              on
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_off_rounded,
              color: on ? accent : AppColors.lunaFaint,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.avisosTitle,
                    style: AppFonts.ui(weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l.avisosBody,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Switch(value: on, activeThumbColor: accent, onChanged: toggle),
          ],
        ),
      ),
    );
  }
}

/// The Sunday notice that Tu semana is ready: off unless turned on here.
class _WeekNoticeCard extends ConsumerWidget {
  const _WeekNoticeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: _SwitchRow(
        icon: Icons.date_range_rounded,
        title: l.weekNoticeTitle,
        body: l.weekNoticeBody,
        value: ref.watch(weekNoticeProvider),
        onChanged: (v) async {
          await setWeekNotice(ref, v);
          // Asking for the permission too, as the notices' own switch does.
          if (v && !ref.read(avisosEnabledProvider)) {
            await ref.read(avisosSchedulerProvider).setEnabled(true);
          }
        },
      ),
    );
  }
}

/// How Buscar shows things: the consoles under Tsuki's covers, and in
/// Sunny, hiding what's already kept and where each title streams.
class _SearchSettingsCard extends ConsumerWidget {
  const _SearchSettingsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final hide = ref.watch(searchHideOwnedProvider);
    final logos = ref.watch(searchLogosProvider);
    final consoles = ref.watch(searchConsolesProvider);
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        children: [
          _SwitchRow(
            icon: Icons.sports_esports_rounded,
            title: l.searchConsoles,
            body: l.searchConsolesBody,
            value: consoles,
            onChanged: (v) => setSearchConsoles(ref, v),
          ),
          const Divider(height: 1, color: Color(0x1AFFFFFF)),
          _SwitchRow(
            icon: hide
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            title: l.searchHideOwned,
            body: l.searchHideOwnedBody,
            value: hide,
            onChanged: (v) => setSearchHideOwned(ref, v),
          ),
          const Divider(height: 1, color: Color(0x1AFFFFFF)),
          _SwitchRow(
            icon: Icons.live_tv_rounded,
            title: l.searchLogos,
            body: l.searchLogosBody,
            value: logos,
            onChanged: (v) => setSearchLogos(ref, v),
          ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.body,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final accent = AmbientPalette.of(context).accent;
    return MergeSemantics(
      child: Pressable(
        radius: AppRadius.chip,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Icon(icon, color: value ? accent : AppColors.lunaFaint),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppFonts.ui(weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      body,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaDim,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Switch(
                value: value,
                activeThumbColor: accent,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Whether Constelar moves: on unless turned off here.
class _MotionCard extends ConsumerWidget {
  const _MotionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final on = ref.watch(animationsOnProvider);
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: _SwitchRow(
        icon: on ? Icons.animation_rounded : Icons.motion_photos_paused_rounded,
        title: l.animationsTitle,
        body: l.animationsBody,
        value: on,
        onChanged: (v) => setAnimationsOn(ref, v),
      ),
    );
  }
}

/// The streaming services the Controller has: where to watch each title
/// says it, and Buscar can look in them alone.
class _MyStreamersCard extends StatelessWidget {
  const _MyStreamersCard();

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l.myStreamersBody,
          style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
        ),
        const SizedBox(height: AppSpacing.md),
        const MyStreamersPicker(),
      ],
    ),
  );
}

/// Whether spoilers wait under a veil: on unless turned off here.
class _SpoilersCard extends ConsumerWidget {
  const _SpoilersCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final on = ref.watch(spoilerGuardProvider);
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: _SwitchRow(
        icon: on ? Icons.visibility_off_rounded : Icons.visibility_rounded,
        title: l.spoilersTitle,
        body: l.spoilersBody,
        value: on,
        onChanged: (v) => setSpoilerGuard(ref, v),
      ),
    );
  }
}

/// The language Constelar speaks: the phone's, or one chosen here.
class _LanguagePicker extends ConsumerWidget {
  const _LanguagePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(appLanguageProvider);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final lang in AppLanguage.values)
          GlassChip(
            label: lang.label(context.l),
            selected: lang == current,
            onTap: () => ref.read(languageActionsProvider).choose(lang),
          ),
      ],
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
                          SeronSource.racha ||
                          SeronSource.solenRacha => AppColors.brasa,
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
