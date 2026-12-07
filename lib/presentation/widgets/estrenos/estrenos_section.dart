import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/estrenos.dart';
import '../../../l10n/l10n.dart';
import '../../state/estrenos_providers.dart';
import '../glass/glass.dart';
import '../glass/glass_controls.dart';

/// "Recién salido": at the top of Biblioteca, what the Controller was
/// waiting for and just came out. Nothing when there's nothing.
class EstrenosSection extends ConsumerWidget {
  const EstrenosSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(libraryEstrenosProvider);
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(context.l.estrenosTitle),
          for (final (i, e) in list.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _EstrenoRow(estreno: e),
          ],
        ],
      ),
    );
  }
}

class _EstrenoRow extends StatelessWidget {
  const _EstrenoRow({required this.estreno});

  final Estreno estreno;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final accent = AmbientPalette.of(context).accent;
    final e = estreno;
    final day = formatDay(e.date);
    final game = e.kind == EstrenoKind.game;
    final detail = game
        ? l.estrenoGameOut(day)
        : (e.season != null && e.episode != null
              ? l.estrenoEpisode(e.season!, e.episode!, day)
              : l.estrenoEpisodeDate(day));
    return Semantics(
      button: true,
      label: '${e.title}. $detail',
      excludeSemantics: true,
      child: GlassCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        tint: accent,
        glow: 0.25,
        onTap: () => context.push(
          game ? '/juego/${e.id}' : '/pelicula/${Uri.encodeComponent(e.id)}',
        ),
        child: Row(
          children: [
            Icon(
              game ? Icons.rocket_launch_rounded : Icons.live_tv_rounded,
              size: 22,
              color: accent,
              shadows: [Shadow(color: accent, blurRadius: 12)],
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
      ),
    );
  }
}
