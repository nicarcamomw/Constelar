import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/lore/hermandades.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../../l10n/l10n.dart';
import '../../state/lore_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/lore/lore_page.dart';
import '../../widgets/pressable.dart';

/// What still keeps [h] closed, or null when it can be read.
String? _locked(
  AppLocalizations l,
  Hermandad h,
  Set<String> earned,
  int level,
) {
  final missing = h.members.length - h.earnedOf(earned);
  if (missing > 0) return l.hermandadMissing(missing);
  final seal = sealOf(h.chapter, level);
  return seal == null ? null : l.loreSealed(seal.index + 1, seal.level);
}

/// The faces of a brotherhood, those not earned yet as a "?".
class _Members extends ConsumerWidget {
  const _Members({required this.members, required this.earned, this.size = 40});
  final List<Usurpador> members;
  final Set<String> earned;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: [
      for (final u in members)
        Semantics(
          button: true,
          label: earned.contains(u.id)
              ? loreOf(context, ref).name(u)
              : context.l.unknownUsurpador,
          excludeSemantics: true,
          onTap: () => context.push('/usurpador/${u.id}'),
          child: Pressable(
            radius: AppRadius.pill,
            onTap: () => context.push('/usurpador/${u.id}'),
            child: FaceOrUnknown(
              usurpador: u,
              known: earned.contains(u.id),
              size: size,
            ),
          ),
        ),
    ],
  );
}

List<Usurpador> _membersOf(Hermandad h) => [
  for (final id in h.members) ?UsurpadorCatalog.byId(id),
];

/// A brotherhood in a list. Its name shows from the start: it's what makes
/// one want the rest of it.
class HermandadTile extends ConsumerWidget {
  const HermandadTile({super.key, required this.hermandad});
  final Hermandad hermandad;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earned = ref.watch(earnedByIdProvider).keys.toSet();
    final level = ref.watch(seronStandingProvider).level;
    final l = context.l;
    final locked = _locked(l, hermandad, earned, level);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: GlassCard(
        tint: locked == null ? AppColors.completo : null,
        glow: locked == null ? 0.2 : 0,
        onTap: () => context.push('/hermandad/${hermandad.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loreOf(context, ref).hermandad(hermandad).title,
              style: AppFonts.ui(
                size: AppFontSize.title,
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              locked ?? loreOf(context, ref).hermandadLine(hermandad),
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _Members(members: _membersOf(hermandad), earned: earned),
          ],
        ),
      ),
    );
  }
}

/// A brotherhood, to read.
class HermandadScreen extends ConsumerWidget {
  const HermandadScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = Hermandades.byId(id);
    if (h == null) return const GonePage();
    final earned = ref.watch(earnedByIdProvider).keys.toSet();
    final level = ref.watch(seronStandingProvider).level;
    final l = context.l;
    final lore = loreOf(context, ref);
    final said = lore.hermandad(h);
    return LorePage(
      kicker: l.hermandadesTitle,
      color: AppColors.completo,
      title: said.title,
      // Its name is no secret (the list shows it), only its story.
      titleKnown: true,
      paragraphs: said.paragraphs,
      locked: _locked(l, h, earned, level),
      seed: 83,
      header: [
        const SizedBox(height: AppSpacing.sm),
        Text(
          lore.hermandadLine(h),
          style: AppFonts.ui(
            size: AppFontSize.bodyLg,
            color: AppColors.lunaDim,
            height: 1.4,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _Members(members: _membersOf(h), earned: earned, size: 56),
      ],
    );
  }
}
