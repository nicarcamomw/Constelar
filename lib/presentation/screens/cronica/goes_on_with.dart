import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../../l10n/l10n.dart';
import '../../state/lore_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';

/// Under a chapter just read: the Usurpadores, of those already earned,
/// whose own story goes on from it. Nothing if there are none.
class GoesOnWith extends ConsumerWidget {
  const GoesOnWith(this.from, {super.key});

  /// Whether a chapter of their story is the one that goes on.
  final bool Function(StoryChapter) from;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earned = ref.watch(earnedByIdProvider);
    final goesOn = [
      for (final u in UsurpadorCatalog.all)
        if (earned.containsKey(u.id) && u.story.any(from)) u,
    ];
    if (goesOn.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(context.l.cronicaGoesOn),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [for (final u in goesOn) _Whose(usurpador: u)],
          ),
        ],
      ),
    );
  }
}

class _Whose extends ConsumerWidget {
  const _Whose({required this.usurpador});
  final Usurpador usurpador;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = usurpador;
    return Semantics(
      button: true,
      child: GlassCard(
        tint: u.rarity.color,
        glow: 0.2,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        onTap: () => context.push('/usurpador/${u.id}'),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            UsurpadorAvatar(usurpador: u, size: 32),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                loreOf(context, ref).name(u),
                style: AppFonts.ui(weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
