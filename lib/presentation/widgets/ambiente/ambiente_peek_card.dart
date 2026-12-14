import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/logic/tonight.dart';
import '../../../l10n/l10n.dart';
import '../../screens/library/library_screen.dart'
    show gameTonightReason, gamesNotOutYet;
import '../../screens/sunny/movies/movie_library_screen.dart'
    show movieTonightReason;
import '../../screens/sunny/movies/movie_visuals.dart' show MoviePoster;
import '../../state/estrenos_providers.dart';
import '../../state/library_providers.dart';
import '../../state/movie_providers.dart';
import '../game/game_visuals.dart';
import '../glass/glass.dart';

/// What waits on the other side, seen from the switch while it's held: the
/// first thing for tonight there, its news, and how much it holds. Only
/// looked at, never touched: letting go hides it.
class AmbientePeekCard extends ConsumerWidget {
  const AmbientePeekCard({super.key, required this.ambiente});

  /// The side being looked at (not the one the app is in).
  final Ambiente ambiente;

  static const coverWidth = 34.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final sunny = ambiente == Ambiente.sunny;
    final light = sunny ? SunnyColors.sol : AppColors.seron;
    ref.watch(hourTurnProvider);
    final now = ref.watch(clockProvider)();
    final news = ref.watch(otherAmbienteNewsCountProvider);

    Widget? cover;
    String? title;
    ({IconData icon, String text})? why;
    final String counts;
    if (sunny) {
      final movies = ref.watch(moviesProvider).value ?? const [];
      final stats = ref.watch(movieStatsProvider);
      final pick = tonightMovies(
        movies,
        now,
        topGenre: stats.topGenre,
        count: 1,
      ).firstOrNull;
      if (pick != null) {
        cover = MoviePoster(
          url: pick.item.posterUrl,
          title: pick.item.title,
          width: coverWidth,
        );
        title = pick.item.title;
        why = movieTonightReason(l, pick, now);
      }
      counts = l.peekSunnyCounts(stats.seen, stats.toSee);
    } else {
      final games = ref.watch(gamesProvider).value ?? const [];
      final stats = ref.watch(libraryStatsProvider);
      final pick = tonightGames(
        games,
        now,
        notYet: gamesNotOutYet(ref, games, now),
        count: 1,
      ).firstOrNull;
      if (pick != null) {
        cover = GameCover(
          game: pick.item,
          width: coverWidth,
          dimAbandoned: false,
        );
        title = pick.item.title;
        why = gameTonightReason(l, pick, now);
      }
      counts = '${l.worldsCount(stats.total)} · ${l.starsCount(stats.stars)}';
    }

    final faint = AppFonts.ui(
      size: AppFontSize.caption,
      color: AppColors.lunaFaint,
    );
    // Over the moon or the sun: a deeper pane than the page's cards, so it
    // reads whatever passes behind.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.abismo.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: GlassCard(
        glow: 0.2,
        tint: light,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  sunny ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                  size: 16,
                  color: light,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  sunny ? l.ambienteSunny : l.ambienteTsuki,
                  style: AppFonts.ui(
                    size: AppFontSize.body,
                    weight: FontWeight.w600,
                    color: AppColors.luna,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    counts,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: faint,
                  ),
                ),
              ],
            ),
            if (title != null && why != null) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  ?cover,
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.ui(
                            size: AppFontSize.body,
                            weight: FontWeight.w600,
                            color: AppColors.luna,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(why.icon, size: 13, color: light),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                why.text,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: faint,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            if (news > 0) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 14, color: light),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l.peekNews(news),
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.luna,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Icon(Icons.swipe_rounded, size: 14, color: AppColors.lunaFaint),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(l.peekHint, style: faint)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
