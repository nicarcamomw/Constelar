import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/seron.dart';
import '../../../domain/stats/insights.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../navigation/app_shell.dart';
import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../../state/sky_providers.dart';
import '../../widgets/sky/asobi_sky.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/game/game_visuals.dart' show formatHours;
import '../../widgets/usurpador/usurpador_visuals.dart';
import '../stats/stats_screen.dart' show insightsProvider;
import '../home/home_screen.dart' show formatSeron;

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
        enter(Text('Perfil', style: AppFonts.display(size: AppFontSize.display))),
        const SizedBox(height: AppSpacing.lg),
        enter(
          GlassCard(
            tint: AppColors.seron,
            glow: 0.5,
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [AppColors.nebulosa, AppColors.abismo]),
                    border: Border.all(color: AppColors.seron.withValues(alpha: 0.6)),
                    boxShadow: [BoxShadow(color: AppColors.seron.withValues(alpha: 0.3), blurRadius: 18)],
                  ),
                  alignment: Alignment.center,
                  child: Text('己', style: AppFonts.kanji(size: 24, color: AppColors.luna)),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Controlador de Asobi', style: AppFonts.label()),
                      const SizedBox(height: 2),
                      Text(
                        '${standing.rank.label} · Nv. ${standing.level}',
                        style: AppFonts.ui(size: AppFontSize.titleLg, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatSeron(standing.seron)} Seron · ${stats.stars} estrellas',
                        style: AppFonts.ui(color: AppColors.lunaDim),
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
            'Usurpadores · Trofeos',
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
          enter(const SectionLabel('Registro de Seron')),
          enter(_Ledger(entries: ledger.take(6).toList())),
        ],
        const SizedBox(height: AppSpacing.xl),
        enter(const SectionLabel('El cielo de Asobi')),
        enter(_SkyCard(stars: stats.stars)),
        const SizedBox(height: AppSpacing.xl),
        enter(const SectionLabel('Estadísticas')),
        enter(const _StatsCard()),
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
                Text(open ? 'Tus mundos en números' : 'Se abre con ${formatSeron(Insights.seron)} Seron',
                    style: AppFonts.ui(size: AppFontSize.bodyLg, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  open
                      ? '${formatHours(i!.hours)} · terminas el ${(i.finishRate * 100).round()} % de lo que empiezas'
                      : 'Horas por constelación, estrellas por mes y de dónde viene tu Seron.',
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
            unlocked ? u.epithet : 'Revelado al ${(progress * 100).floor()} %',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(size: AppFontSize.caption, color: unlocked ? c : AppColors.lunaFaint),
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
                        ? 'Termina un juego y se encenderá tu primera estrella.'
                        : '${map.lit} ${map.lit == 1 ? 'estrella' : 'estrellas'} en '
                            '$constellations ${constellations == 1 ? 'constelación' : 'constelaciones'}',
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
class _Ledger extends StatelessWidget {
  const _Ledger({required this.entries});
  final List<SeronEntry> entries;

  @override
  Widget build(BuildContext context) {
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
                      style: AppFonts.ui(color: e.source == SeronSource.completo ? AppColors.completo : AppColors.seron, weight: FontWeight.w700),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      e.source.describe(e.title),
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

const _months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

/// "29 nov", or "29 nov 2025" outside this year.
String formatDay(DateTime d, {DateTime? now}) {
  final sameYear = d.year == (now ?? DateTime.now()).year;
  return '${d.day} ${_months[d.month - 1]}${sameYear ? '' : ' ${d.year}'}';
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
            'Más Usurpadores vienen en camino',
            textAlign: TextAlign.center,
            style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint, height: 1.4),
          ),
        ],
      ),
    );
  }
}
