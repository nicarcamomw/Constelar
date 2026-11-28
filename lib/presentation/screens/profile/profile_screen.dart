import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/masks/mask.dart';
import '../../../domain/masks/mask_catalog.dart';
import '../../navigation/app_shell.dart';
import '../../state/library_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/mask/mask_visuals.dart';
import '../home/home_screen.dart' show formatSeron;

/// Perfil: your rank, your Usurpadores and (Fase 4) the sky of Asobi.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standing = ref.watch(seronStandingProvider);
    final stats = ref.watch(libraryStatsProvider);
    final top = MediaQuery.paddingOf(context).top;
    final unlocked = MaskCatalog.all.where((m) => m.unlockedAt(standing.seron)).length;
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
        enter(GlassCard(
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
                    Text('${standing.rank.label} · Nv. ${standing.level}',
                        style: AppFonts.ui(size: AppFontSize.titleLg, weight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('${formatSeron(standing.seron)} Seron · ${stats.stars} estrellas',
                        style: AppFonts.ui(color: AppColors.lunaDim)),
                  ],
                ),
              ),
            ],
          ),
        )),
        const SizedBox(height: AppSpacing.xl),
        enter(SectionLabel(
          'Usurpadores',
          trailing: Text('$unlocked / ${MaskCatalog.all.length}', style: AppFonts.label(color: AppColors.astral)),
        )),
        enter(GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          childAspectRatio: 0.72,
          children: [
            for (final m in MaskCatalog.all) _MaskTile(mask: m, unlocked: m.unlockedAt(standing.seron)),
            const _ComingTile(),
          ],
        )),
        const SizedBox(height: AppSpacing.xl),
        enter(const SectionLabel('El cielo de Asobi')),
        enter(GlassCard(
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: AppColors.astral),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text('Cada juego terminado será una estrella, y cada género una constelación.',
                    style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text('FASE 4', style: AppFonts.label(color: AppColors.astral)),
            ],
          ),
        )),
      ],
    );
  }
}

class _MaskTile extends StatelessWidget {
  const _MaskTile({required this.mask, required this.unlocked});
  final Mask mask;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: unlocked ? mask.rarity.color : null,
      glow: unlocked ? 0.5 : 0,
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => showMaskSheet(context, mask, unlocked: unlocked),
      child: Column(
        children: [
          Align(alignment: Alignment.topRight, child: RarityBadge(mask.rarity)),
          Expanded(child: Center(child: MaskArt(mask: mask, unlocked: unlocked, size: 110, heroTag: 'mask-${mask.id}'))),
          Text(unlocked ? mask.name : '???', style: AppFonts.ui(size: AppFontSize.title, weight: FontWeight.w600)),
          Text(unlocked ? mask.kanji : '${formatSeron(mask.seron)} Seron',
              style: unlocked ? AppFonts.kanji(size: AppFontSize.body) : AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint)),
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
          Text('面', style: AppFonts.kanji(size: 36, color: AppColors.lunaFaint)),
          const SizedBox(height: AppSpacing.md),
          Text('Más Usurpadores vienen en camino',
              textAlign: TextAlign.center, style: AppFonts.ui(size: AppFontSize.caption, color: AppColors.lunaFaint, height: 1.4)),
        ],
      ),
    );
  }
}

/// A Usurpador up close: its art floating, its name and its story.
Future<void> showMaskSheet(BuildContext context, Mask mask, {required bool unlocked}) {
  return showGlassSheet(
    context,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, AppSpacing.xl),
      child: Column(
        children: [
          FloatingMask(child: MaskArt(mask: mask, unlocked: unlocked, size: 230)),
          const SizedBox(height: AppSpacing.md),
          RarityBadge(mask.rarity),
          const SizedBox(height: AppSpacing.md),
          if (unlocked) ...[
            Text(mask.kanji, style: AppFonts.kanji(size: AppFontSize.headline, color: mask.rarity.color)),
            const SizedBox(height: AppSpacing.xs),
            Text(mask.name, style: AppFonts.display(size: AppFontSize.display)),
            const SizedBox(height: AppSpacing.xs),
            Text(mask.epithet, style: AppFonts.ui(color: mask.rarity.color, weight: FontWeight.w500, letterSpacing: 0.3)),
            const SizedBox(height: AppSpacing.xl),
            for (final p in mask.lore)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Text(p, style: AppFonts.ui(size: AppFontSize.bodyLg, color: AppColors.lunaDim, height: 1.55)),
              ),
          ] else ...[
            Text('Usurpador desconocido', style: AppFonts.display(size: AppFontSize.headline)),
            const SizedBox(height: AppSpacing.md),
            Text('«${mask.hint}»', textAlign: TextAlign.center, style: AppFonts.ui(size: AppFontSize.bodyLg, color: AppColors.lunaDim)),
            const SizedBox(height: AppSpacing.lg),
            Text('Se revela con ${formatSeron(mask.seron)} Seron', style: AppFonts.label(color: AppColors.seron)),
          ],
        ],
      ),
    ),
  );
}
