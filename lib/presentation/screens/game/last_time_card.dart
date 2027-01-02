import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show toBeginningOfSentenceCase;

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/last_time.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/unfold.dart';

/// Back after some days: when they were last here, what they did and what
/// they wrote. Nothing while it's still fresh.
class LastTimeSection extends ConsumerWidget {
  const LastTimeSection({super.key, required this.game, required this.kept});
  final Game game;
  final bool kept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = kept && game.status == GameStatus.jugando
        ? LastTime.of(
            game,
            ref.watch(gameEventsProvider(game.id)).value ?? const [],
            now: ref.watch(todayProvider),
          )
        : null;
    return Unfold(
      open: last != null,
      child: last == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: LastTimeCard(game: game, last: last),
            ),
    );
  }
}

class LastTimeCard extends StatelessWidget {
  const LastTimeCard({super.key, required this.game, required this.last});
  final Game game;
  final LastTime last;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final did = [
      if (last.hours > 0) l.lastTimeHours(formatHours(last.hours)),
      if (last.logros > 0)
        PlatformFamily.of(game.platform ?? '') == PlatformFamily.playstation
            ? l.lastTimeTrophies(last.logros)
            : l.lastTimeLogros(last.logros),
    ].join(' · ');
    // The stop's own is told right under, with the way; the rank's too.
    final note =
        last.note == game.camino?.here.note ||
            last.note == game.rango?.here.note
        ? null
        : last.note;
    return GlassCard(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.lastTimeTitle.toUpperCase(),
                    style: AppFonts.label(),
                  ),
                ),
                Text(
                  formatDay(
                    last.at,
                    now: last.at.add(Duration(days: last.days)),
                  ),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              toBeginningOfSentenceCase(l.lastTimeAgo(last.days)),
              style: AppFonts.ui(
                size: AppFontSize.titleLg,
                weight: FontWeight.w600,
              ),
            ),
            if (did.isNotEmpty)
              Text(did, style: AppFonts.ui(color: AppColors.lunaDim)),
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
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
