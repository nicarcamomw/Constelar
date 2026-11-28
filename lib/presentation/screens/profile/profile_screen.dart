import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';

import 'package:go_router/go_router.dart';

import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../navigation/app_shell.dart';
import '../../state/library_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';
import '../home/home_screen.dart' show formatSeron;

/// Perfil: your rank, your Usurpadores and (Fase 4) the sky of Asobi.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standing = ref.watch(seronStandingProvider);
    final stats = ref.watch(libraryStatsProvider);
    final top = MediaQuery.paddingOf(context).top;
    final unlocked = UsurpadorCatalog.all.where((m) => m.unlockedAt(standing.seron)).length;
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
              for (final u in UsurpadorCatalog.all) _TrophyTile(usurpador: u, unlocked: u.unlockedAt(standing.seron)),
              const _ComingTile(),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        enter(const SectionLabel('El cielo de Asobi')),
        enter(
          GlassCard(
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: AppColors.astral),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Cada juego terminado será una estrella, y cada género una constelación.',
                    style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text('FASE 4', style: AppFonts.label(color: AppColors.astral)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A trophy: the Usurpador standing in its light, or its silhouette.
class _TrophyTile extends StatelessWidget {
  const _TrophyTile({required this.usurpador, required this.unlocked});
  final Usurpador usurpador;
  final bool unlocked;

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
            unlocked ? u.epithet : '${formatSeron(u.seron)} Seron',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(size: AppFontSize.caption, color: unlocked ? c : AppColors.lunaFaint),
          ),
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
            'Más Usurpadores vienen en camino',
            textAlign: TextAlign.center,
            style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint, height: 1.4),
          ),
        ],
      ),
    );
  }
}
