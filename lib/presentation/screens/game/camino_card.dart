import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/camino.dart';
import '../../../domain/entities/game.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/game/camino_sky.dart';
import '../../widgets/glass/glass.dart';
import 'camino_sheets.dart';

/// Where the Controller is in a world, on its ficha: its constellation, the
/// stop they're at and what they were about to do. With none yet, the way
/// to write it down.
class CaminoCard extends ConsumerWidget {
  const CaminoCard({super.key, required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final color = CoverTone.of(context, AppColors.seron);
    final camino = game.camino;
    final actions = ref.read(libraryActionsProvider);
    final clock = ref.read(clockProvider);
    if (camino == null) {
      return GlassCard(
        onTap: () => startCamino(context, actions, game, clock: clock),
        child: Row(
          children: [
            Icon(Icons.route_rounded, color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.caminoTitle,
                    style: AppFonts.ui(weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l.caminoInvite,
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
    final whole = game.status.isStar;
    final note = whole ? null : camino.here.note;
    return GlassCard(
      tint: color,
      glow: 0.35,
      onTap: () => GoRouter.maybeOf(context)?.push(caminoRoute(game)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.caminoTitle.toUpperCase(),
                  style: AppFonts.label(color: color),
                ),
              ),
              Text(
                _count(l, camino, whole: whole),
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  weight: FontWeight.w600,
                  color: AppColors.lunaDim,
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.lunaFaint,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          CaminoSky(id: game.id, camino: camino, whole: whole, color: color),
          const SizedBox(height: AppSpacing.xs),
          if (!whole) ...[
            Text(l.caminoHere, style: AppFonts.ui(color: AppColors.lunaDim)),
            const SizedBox(height: 2),
          ],
          Text(
            whole ? l.caminoWhole : l.stopName(camino, camino.at - 1),
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          if (note != null) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.edit_note_rounded,
                    size: 16,
                    color: AppColors.lunaFaint,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    note,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(color: AppColors.lunaDim),
                  ),
                ),
              ],
            ),
          ],
          if (game.status == GameStatus.jugando) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: camino.atEnd
                      ? CaminoButton(
                          label: l.caminoEnd,
                          icon: Icons.star_rounded,
                          color: color,
                          onTap: () => actions.setStatusOf(
                            game.id,
                            GameStatus.terminado,
                          ),
                        )
                      : CaminoButton(
                          label: l.caminoNext,
                          icon: Icons.auto_awesome_rounded,
                          color: color,
                          onTap: () => arriveCamino(
                            context,
                            actions,
                            game,
                            clock: clock,
                          ),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: CaminoButton(
                    label: l.sessionNote,
                    icon: Icons.edit_rounded,
                    color: color,
                    filled: false,
                    onTap: () =>
                        editParada(context, actions, game, camino.at - 1),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _count(AppLocalizations l, Camino c, {required bool whole}) =>
      whole || c.total == null
      ? l.caminoStops(whole ? c.total ?? c.at : c.at)
      : l.caminoOf(c.at, c.total!);
}
