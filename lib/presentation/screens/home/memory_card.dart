import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/live_watch.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/logic/un_dia_como_hoy.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../state/memory_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../sunny/movies/movie_visuals.dart' show MoviePoster;

/// Un día como hoy on Inicio: what was finished or seen on this date in
/// earlier years, each opening its ficha. Nothing on a day with no past.
class MemoryCard extends ConsumerWidget {
  const MemoryCard({super.key, required this.ambiente});

  final Ambiente ambiente;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memories = ref.watchLive(memoriesProvider(ambiente));
    if (memories.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(context.l.memoryTitle),
        for (final (i, m) in memories.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          _MemoryRow(m),
        ],
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _MemoryRow extends StatelessWidget {
  const _MemoryRow(this.memory);
  final Memory memory;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final game = memory.game, movie = memory.movie;
    final accent = movie != null ? SunnyColors.sol : AppColors.seron;
    return GlassCard(
      tint: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => context.push(
        game != null
            ? '/juego/${game.id}'
            : '/pelicula/${Uri.encodeComponent(movie!.id)}',
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 42,
              height: 56,
              child: game != null
                  ? GameCover(game: game, width: 42)
                  : MoviePoster(
                      url: MovieResult.image(movie!.poster, 'w185'),
                      title: movie.title,
                      width: 42,
                      named: false,
                    ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.memoryYears(memory.years),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    weight: FontWeight.w600,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  game != null
                      ? l.memoryFinished(memory.title)
                      : l.memorySeen(memory.title),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(weight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaDim),
        ],
      ),
    );
  }
}
