import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/lore/lazos.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../../l10n/l10n.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';

extension LazoWords on AppLocalizations {
  String lazoKind(LazoKind k) => switch (k) {
    LazoKind.amor => lazoAmor,
    LazoKind.familia => lazoFamilia,
    LazoKind.rivalidad => lazoRivalidad,
    LazoKind.maestro => lazoMaestro,
    LazoKind.deuda => lazoDeuda,
    LazoKind.pacto => lazoPacto,
  };
}

/// What a Lazo's row says while it's closed: who is missing, without
/// naming a Usurpador the Controller hasn't met.
String _lockedHint(AppLocalizations l, Lazo lazo, Set<String> earned) {
  final missing = [lazo.a, lazo.b].where((id) => !earned.contains(id));
  if (missing.length != 1) return l.lazoLockedBoth;
  final u = UsurpadorCatalog.byId(missing.first);
  return u == null
      ? l.lazoLockedBoth
      : l.lazoLockedRarity(l.rarityCode(u.rarity));
}

String _names(AppLocalizations l, Lazo lazo) => l.lazoBetween(
  UsurpadorCatalog.byId(lazo.a)?.name ?? lazo.a,
  UsurpadorCatalog.byId(lazo.b)?.name ?? lazo.b,
);

/// A Lazo in a list: its title and the two it ties when open, what it's
/// waiting for when not.
class LazoTile extends ConsumerWidget {
  const LazoTile({super.key, required this.lazo});
  final Lazo lazo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earned = ref.watch(earnedByIdProvider).keys.toSet();
    final open = lazo.openWith(earned);
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: GlassCard(
        tint: open ? AppColors.astral : null,
        glow: open ? 0.2 : 0,
        onTap: open ? () => context.push('/lazo/${lazo.id}') : null,
        child: Row(
          children: [
            Icon(
              open ? Icons.link_rounded : Icons.lock_outline_rounded,
              color: open ? AppColors.astral : AppColors.lunaFaint,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    open ? lazo.chapter.title : l.lazoKind(lazo.kind),
                    style: AppFonts.ui(
                      size: AppFontSize.title,
                      weight: FontWeight.w600,
                      color: open ? AppColors.luna : AppColors.lunaDim,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    open
                        ? '${_names(l, lazo)} · ${l.lazoKind(lazo.kind)}'
                        : _lockedHint(l, lazo, earned),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                ],
              ),
            ),
            if (open)
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.lunaFaint,
              ),
          ],
        ),
      ),
    );
  }
}

/// One Lazo, to read.
class LazoScreen extends ConsumerWidget {
  const LazoScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lazo = Lazos.byId(id);
    final earned = ref.watch(earnedByIdProvider).keys.toSet();
    if (lazo == null) {
      return const Scaffold(backgroundColor: AppColors.vacio);
    }
    final open = lazo.openWith(earned);
    final a = UsurpadorCatalog.byId(lazo.a);
    final b = UsurpadorCatalog.byId(lazo.b);
    final color = (a?.rarity ?? Rarity.r).color;
    final l = context.l;

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 97),
          ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              MediaQuery.paddingOf(context).top + 76,
              AppSpacing.page,
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              Text(
                '${l.lazosTitle} · ${l.lazoKind(lazo.kind)}'.toUpperCase(),
                style: AppFonts.label(color: color),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                open ? lazo.chapter.title : '???',
                style: AppFonts.display(size: AppFontSize.display),
              ),
              if (open && a != null && b != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l.lazoBetween(a.name, b.name),
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              GlassCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: open
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (i, p) in lazo.chapter.paragraphs.indexed)
                            Padding(
                              padding: EdgeInsets.only(
                                top: i == 0 ? 0 : AppSpacing.lg,
                              ),
                              child: Text(
                                p,
                                style: AppFonts.ui(
                                  size: AppFontSize.bodyLg + 1,
                                  color: AppColors.luna.withValues(alpha: 0.85),
                                  height: 1.65,
                                ),
                              ),
                            ),
                        ],
                      )
                    : Text(
                        _lockedHint(l, lazo, earned),
                        textAlign: TextAlign.center,
                        style: AppFonts.ui(color: AppColors.lunaDim),
                      ),
              ).animate().fadeIn(duration: AppMotion.slow),
            ],
          ),
          const TopScrim(),
          Positioned(
            top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
            left: AppSpacing.page,
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: l.back,
              onTap: () => Navigator.maybePop(context),
            ),
          ),
        ],
      ),
    );
  }
}
