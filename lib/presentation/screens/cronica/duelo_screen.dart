import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/lore/duelos.dart';
import '../../../domain/lore/lore_texts.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../../l10n/l10n.dart';
import '../../state/lore_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/lore/lore_page.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';

/// What still keeps [d] closed, or null when it can be read.
String? _locked(AppLocalizations l, Duelo d, Set<String> earned, int level) {
  if (!d.openWith(earned)) {
    return missingOfTwo(
      l,
      UsurpadorCatalog.byId(d.a),
      UsurpadorCatalog.byId(d.b),
      earned,
    );
  }
  final seal = sealOf(d.chapter, level);
  return seal == null ? null : l.loreSealed(seal.index + 1, seal.level);
}

String _result(AppLocalizations l, LoreTexts lore, Duelo d) {
  final u = d.winner == null ? null : UsurpadorCatalog.byId(d.winner!);
  return u == null ? l.dueloNoWinner : l.dueloWinner(lore.name(u));
}

/// A duel in a list: the two faces with "VS" between them, and what they
/// fight over once both are known.
class DueloTile extends ConsumerWidget {
  const DueloTile({super.key, required this.duelo});
  final Duelo duelo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = UsurpadorCatalog.byId(duelo.a);
    final b = UsurpadorCatalog.byId(duelo.b);
    if (a == null || b == null) return const SizedBox.shrink();
    final earned = ref.watch(earnedByIdProvider).keys.toSet();
    final level = ref.watch(seronStandingProvider).level;
    final l = context.l;
    final lore = loreOf(context, ref);
    final locked = _locked(l, duelo, earned, level);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: GlassCard(
        tint: locked == null ? a.rarity.color : null,
        glow: locked == null ? 0.2 : 0,
        onTap: () => context.push('/duelo/${duelo.id}'),
        child: Row(
          children: [
            FaceOrUnknown(usurpador: a, known: earned.contains(a.id), size: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Text(
                'VS',
                style: AppFonts.label(color: AppColors.lunaDim),
              ),
            ),
            FaceOrUnknown(usurpador: b, known: earned.contains(b.id), size: 40),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    locked == null
                        ? lore.duelo(duelo).title
                        : l.lazoLockedTitle,
                    style: AppFonts.ui(
                      size: AppFontSize.title,
                      weight: FontWeight.w600,
                      color: locked == null
                          ? AppColors.luna
                          : AppColors.lunaDim,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    locked ?? _result(l, lore, duelo),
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
      ),
    );
  }
}

/// A duel, to read: the two standing face to face, why they fight, how it
/// went and who won, if anyone did.
class DueloScreen extends ConsumerWidget {
  const DueloScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duelo = Duelos.byId(id);
    final a = duelo == null ? null : UsurpadorCatalog.byId(duelo.a);
    final b = duelo == null ? null : UsurpadorCatalog.byId(duelo.b);
    if (duelo == null || a == null || b == null) return const GonePage();
    final earned = ref.watch(earnedByIdProvider).keys.toSet();
    final level = ref.watch(seronStandingProvider).level;
    final l = context.l;
    final lore = loreOf(context, ref);
    final said = lore.duelo(duelo);
    final locked = _locked(l, duelo, earned, level);

    return LorePage(
      kicker: l.duelosTitle,
      color: a.rarity.color,
      title: said.title,
      paragraphs: said.paragraphs,
      locked: locked,
      seed: 61,
      header: [
        const SizedBox(height: AppSpacing.lg),
        _FaceToFace(
          a: a,
          b: b,
          lore: lore,
          earned: earned,
          winner: locked == null ? duelo.winner : null,
        ),
        if (duelo.openWith(earned)) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            lore.dueloWhy(duelo),
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.titleLg,
              color: AppColors.lunaDim,
              height: 1.4,
            ),
          ),
        ],
        if (locked == null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            _result(l, lore, duelo).toUpperCase(),
            textAlign: TextAlign.center,
            style: AppFonts.label(color: AppColors.completo),
          ),
        ],
      ],
    );
  }
}

class _FaceToFace extends StatelessWidget {
  const _FaceToFace({
    required this.a,
    required this.b,
    required this.lore,
    required this.earned,
    required this.winner,
  });

  final Usurpador a, b;
  final LoreTexts lore;
  final Set<String> earned;
  final String? winner;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final height = math.min((box.maxWidth - 32) / 1.5, 320.0);
      Widget side(Usurpador u) {
        final known = earned.contains(u.id);
        return Expanded(
          child: Column(
            children: [
              Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  PedestalLight(
                    color: u.rarity.color,
                    width: height * 0.7,
                    strength: known ? 1 : 0.4,
                  ),
                  UsurpadorFigure(
                    usurpador: u,
                    unlocked: known,
                    height: height,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                known ? lore.name(u) : context.l.unknownUsurpador,
                textAlign: TextAlign.center,
                style: AppFonts.ui(
                  size: AppFontSize.title,
                  weight: FontWeight.w700,
                  color: winner == u.id ? AppColors.completo : AppColors.luna,
                ),
              ),
            ],
          ),
        );
      }

      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          side(a),
          SizedBox(
            width: 32,
            height: height,
            child: Center(
              child: Text(
                'VS',
                textScaler: TextScaler.noScaling,
                style: AppFonts.display(
                  size: AppFontSize.headline,
                  color: AppColors.lunaDim,
                ),
              ),
            ),
          ),
          side(b),
        ],
      );
    },
  );
}
