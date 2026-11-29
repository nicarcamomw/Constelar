import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/seron.dart';
import '../../../domain/progress/avatar_frame.dart';
import '../../../domain/travesias/travesia.dart';
import '../../../domain/stats/insights.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../navigation/app_shell.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../state/language_providers.dart';
import '../../state/sky_providers.dart';
import '../../state/travesia_providers.dart';
import '../../widgets/sky/asobi_sky.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';
import '../../../l10n/l10n.dart';
import '../stats/stats_screen.dart' show insightsProvider;
import '../../widgets/usurpador/framed_avatar.dart';

/// Perfil: your rank, your Usurpadores, your Seron and the sky of Asobi.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standing = ref.watch(seronStandingProvider);
    final stats = ref.watch(libraryStatsProvider);
    final top = MediaQuery.paddingOf(context).top;
    final earned = ref.watch(earnedByIdProvider);
    final progress = ref.watch(controllerProgressProvider);
    final ledger = ref.watch(seronEntriesProvider).value ?? const <SeronEntry>[];
    final unlocked = UsurpadorCatalog.all.where((u) => earned.containsKey(u.id)).length;
    var i = 0;
    Widget enter(Widget w) => w
        .animate(delay: (70 * i++).ms)
        .fadeIn(duration: AppMotion.slow, curve: AppMotion.enter)
        .slideY(begin: 0.05, duration: AppMotion.slow, curve: AppMotion.enter);

    return ListView(
      padding: EdgeInsets.fromLTRB(AppSpacing.page, top + AppSpacing.lg, AppSpacing.page, navBarClearance(context)),
      children: [
        enter(Text(context.l.navProfile, style: AppFonts.display(size: AppFontSize.display))),
        const SizedBox(height: AppSpacing.lg),
        enter(
          GlassCard(
            tint: AppColors.seron,
            glow: 0.5,
            child: Row(
              children: [
                const FramedAvatar(size: 56),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.l.controllerOfAsobi, style: AppFonts.label()),
                      const SizedBox(height: 2),
                      Text(
                        '${context.l.rank(standing.rank)} · ${context.l.levelShort(standing.level)}',
                        style: AppFonts.ui(size: AppFontSize.titleLg, weight: FontWeight.w600),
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
                        context.l.toNextLevel(formatSeron(standing.toNextLevel), standing.level + 1),
                        style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        enter(
          SectionLabel(
            context.l.usurpadoresTrophies,
            trailing: Text(
              '$unlocked / ${UsurpadorCatalog.all.length}',
              style: AppFonts.label(color: AppColors.astral),
            ),
          ),
        ),
        enter(
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            childAspectRatio: 0.58,
            children: [
              for (final u in UsurpadorCatalog.all)
                _TrophyTile(
                  usurpador: u,
                  unlocked: earned.containsKey(u.id),
                  progress: progress == null ? 0 : u.progress(progress),
                ),
              const _ComingTile(),
            ],
          ),
        ),
        if (ledger.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          enter(SectionLabel(context.l.seronLedger)),
          enter(_Ledger(entries: ledger.take(6).toList())),
        ],
        const SizedBox(height: AppSpacing.xl),
        enter(SectionLabel(context.l.skyOfAsobi)),
        enter(_SkyCard(stars: stats.stars)),
        const SizedBox(height: AppSpacing.xl),
        enter(SectionLabel(context.l.statsTitle)),
        enter(const _StatsCard()),
        const SizedBox(height: AppSpacing.xl),
        enter(SectionLabel(context.l.frameLabel)),
        enter(const _FramePicker()),
        const SizedBox(height: AppSpacing.xl),
        enter(SectionLabel(context.l.language)),
        enter(const _LanguagePicker()),
      ],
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
    final i = open ? ref.watch(insightsProvider) : null;
    return GlassCard(
      tint: open ? AppColors.astral : null,
      glow: open ? 0.35 : 0,
      onTap: () => context.push('/estadisticas'),
      child: Row(
        children: [
          Icon(open ? Icons.insights_rounded : Icons.lock_outline_rounded, color: open ? AppColors.astral : AppColors.lunaFaint),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(open ? context.l.statsCardOpen : context.l.statsOpensWith(formatSeron(Insights.seron)),
                    style: AppFonts.ui(size: AppFontSize.bodyLg, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  open
                      ? context.l.statsCardGlimpse(formatHours(i!.hours), (i.finishRate * 100).round())
                      : context.l.statsCardLocked,
                  style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaDim),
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

/// A trophy: the Usurpador standing in its light, or its silhouette.
class _TrophyTile extends StatelessWidget {
  const _TrophyTile({required this.usurpador, required this.unlocked, required this.progress});
  final Usurpador usurpador;
  final bool unlocked;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final u = usurpador;
    final c = u.rarity.color;
    return GlassCard(
      tint: unlocked ? c : null,
      glow: unlocked ? 0.5 : 0,
      padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.md, AppSpacing.sm, AppSpacing.md),
      onTap: () => context.push('/usurpador/${u.id}'),
      child: Column(
        children: [
          Align(alignment: Alignment.topRight, child: RarityBadge(u.rarity)),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  PedestalLight(color: c, width: box.maxWidth, strength: unlocked ? 1 : 0.35),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: UsurpadorFigure(
                      usurpador: u,
                      unlocked: unlocked,
                      height: box.maxHeight - 6,
                      heroTag: 'usurpador-${u.id}',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            unlocked ? u.name : '???',
            style: AppFonts.ui(size: AppFontSize.title, weight: FontWeight.w600),
          ),
          Text(
            unlocked ? u.epithet : context.l.revealedPct((progress * 100).floor()),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(size: AppFontSize.caption, color: unlocked ? c : AppColors.lunaFaint),
          ),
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
            label: context.l.frame(f),
            child: GestureDetector(
              onTap: open ? () => ref.read(frameActionsProvider).wear(f) : null,
              child: AnimatedContainer(
                duration: AppMotion.fast,
                width: 84,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.card - 6),
                  color: f == worn ? f.color.withValues(alpha: 0.12) : const Color(0x0DBFD6FF),
                  border: Border.all(color: f == worn ? f.color.withValues(alpha: 0.6) : const Color(0x1FBFD6FF)),
                ),
                child: Column(
                  children: [
                    Opacity(opacity: open ? 1 : 0.35, child: FramedAvatar(size: 36, frame: f)),
                    const SizedBox(height: 4),
                    Text(
                      open ? context.l.frame(f) : context.l.rank(f.rank),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        weight: f == worn ? FontWeight.w700 : FontWeight.w500,
                        color: open ? AppColors.luna : AppColors.lunaFaint,
                      ),
                    ),
                    if (!open) const Icon(Icons.lock_outline_rounded, size: 11, color: AppColors.lunaFaint),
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
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
              child: SkyThumbnail(map: map),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    map.isDark
                        ? context.l.skyCardDark
                        : context.l.starsInConstellations(context.l.starsCount(map.lit), context.l.constellationsCount(constellations)),
                    style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(Icons.open_in_full_rounded, size: 18, color: AppColors.astral),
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
    final travesias = {for (final t in ref.watch(travesiasProvider).value ?? const <Travesia>[]) t.id: t};
    Travesia? travesiaById(String id) => travesias[id];
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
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
                          SeronSource.racha => AppColors.brasa,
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
                  Text(formatDay(e.at), style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}


class _ComingTile extends StatelessWidget {
  const _ComingTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: const Color(0x26BFD6FF)),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.emoji_events_outlined, size: 34, color: AppColors.lunaFaint),
          const SizedBox(height: AppSpacing.md),
          Text(
            context.l.moreUsurpadores,
            textAlign: TextAlign.center,
            style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint, height: 1.4),
          ),
        ],
      ),
    );
  }
}
