import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/sunny/movie.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../state/adaptation_providers.dart';
import '../../state/movie_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/pressable.dart';
import '../search/search_screen.dart' show ResultCover;
import '../sunny/movies/movie_visuals.dart';

/// The bridge between the two skies, in a game's ficha: the movies and
/// series made from it, in Sunny's light. Nothing at all while it's asked
/// or when there are none: most worlds have none, and a wrong one would
/// be worse. A world finished says so: its story goes on in Sunny.
class AdaptationsCard extends ConsumerWidget {
  const AdaptationsCard({
    super.key,
    required this.game,
    this.margin = const EdgeInsets.only(bottom: AppSpacing.md),
  });
  final Game game;

  /// Around it, only when it shows.
  final EdgeInsets margin;

  static const _tile = 96.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = game.igdbId;
    final list = id == null
        ? const <MovieResult>[]
        : ref.watch(gameAdaptationsProvider(id)).value ?? const [];
    final owned = ref.watch(ownedMovieProvider);
    final l = context.l;
    return _Arrive(
      margin: margin,
      child: list.isEmpty
          ? null
          : _BridgeCard(
              icon: Icons.wb_sunny_rounded,
              color: SunnyColors.sol,
              title: l.bridgeInSunny,
              note: game.status.isStar ? l.bridgeWorldFinished : null,
              height: _tile * 3 / 2 + _wordsRoom(context),
              tiles: [
                for (final r in list)
                  _Tile(
                    width: _tile,
                    label: r.title,
                    year: r.year,
                    lead: KindMark(series: r.isSeries),
                    picture: MoviePoster(
                      url: MovieResult.image(r.poster, 'w185'),
                      title: r.title,
                      named: false,
                      width: _tile,
                    ),
                    mark: switch (owned(r)) {
                      final Movie mine => MovieStatusDot(status: mine.status),
                      null => null,
                    },
                    onTap: () => context.push(
                      '/pelicula/${Uri.encodeComponent(owned(r)?.id ?? Movie.idFor(r.id, series: r.isSeries))}',
                      extra: r,
                    ),
                  ),
              ],
            ),
    );
  }
}

/// The bridge the other way, in a movie's or series' ficha: the worlds it
/// comes from, in Tsuki's light. Only asked when TMDB says it was made
/// from a game. Seen, it says so: its first world waits in Tsuki.
class OriginalsCard extends ConsumerWidget {
  const OriginalsCard({
    super.key,
    required this.title,
    this.seen = false,
    this.margin = const EdgeInsets.only(bottom: AppSpacing.md),
  });
  final TitleRef title;
  final bool seen;

  /// Around it, only when it shows.
  final EdgeInsets margin;

  static const _tile = 96.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(movieOriginalsProvider(title)).value ?? const [];
    final library = ref.watch(libraryByIgdbProvider);
    final l = context.l;
    return _Arrive(
      margin: margin,
      child: list.isEmpty
          ? null
          : _BridgeCard(
              icon: Icons.nightlight_round,
              color: AppColors.seron,
              title: l.bridgeFromTsuki,
              note: seen ? l.bridgeMovieSeen : null,
              height: _tile / kCoverAspect + _wordsRoom(context),
              tiles: [
                for (final g in list)
                  _Tile(
                    width: _tile,
                    label: g.name,
                    year: g.year,
                    picture: ResultCover(result: g, width: _tile),
                    mark: switch (library[g.id]) {
                      final Game mine => _WorldDot(status: mine.status),
                      null => null,
                    },
                    onTap: () => switch (library[g.id]) {
                      final Game mine => context.push('/juego/${mine.id}'),
                      null => context.push(
                        '/juego/igdb/${g.id}',
                        extra: (result: g, similar: true),
                      ),
                    },
                  ),
              ],
            ),
    );
  }
}

/// Grows into place when there's something to show; nothing otherwise.
class _Arrive extends StatelessWidget {
  const _Arrive({required this.margin, required this.child});
  final EdgeInsets margin;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = child;
    // Without motion it's simply there, as [AfterArrival].
    if (MediaQuery.disableAnimationsOf(context)) {
      return c == null
          ? const SizedBox(width: double.infinity)
          : Padding(padding: margin, child: c);
    }
    return AnimatedSize(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: c == null
          ? const SizedBox(width: double.infinity)
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              builder: (_, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, 12 * (1 - t)),
                  child: child,
                ),
              ),
              child: Padding(padding: margin, child: c),
            ),
    );
  }
}

class _BridgeCard extends StatelessWidget {
  const _BridgeCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.tiles,
    required this.height,
    this.note,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? note;
  final List<Widget> tiles;
  final double height;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: color,
      glow: 0.35,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    style: AppFonts.label().copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                0,
              ),
              child: Text(
                note!,
                style: AppFonts.ui(
                  size: AppFontSize.body,
                  color: AppColors.lunaDim,
                  height: 1.35,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: height,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              // The next screenful built ahead: its covers are on their way before
              // the row is swiped to them, sharp as they come into sight.
              scrollCacheExtent: const ScrollCacheExtent.viewport(1),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: tiles.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (_, i) => tiles[i],
            ),
          ),
        ],
      ),
    );
  }
}

/// What goes under a picture: two lines of its name and its year, at any
/// text size.
double _wordsRoom(BuildContext context) => math.max(
  62,
  AppSpacing.xs +
      MediaQuery.textScalerOf(context).scale(AppFontSize.caption) * 1.5 * 3,
);

class _Tile extends StatelessWidget {
  const _Tile({
    required this.width,
    required this.label,
    required this.picture,
    required this.onTap,
    this.year,
    this.lead,
    this.mark,
  });

  final double width;
  final String label;
  final int? year;
  final Widget picture;
  final Widget? lead;
  final Widget? mark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: [label, if (year != null) '$year'].join(', '),
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  picture,
                  if (mark != null) Positioned(top: 6, right: 6, child: mark!),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (lead != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: lead!,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (year != null)
                Text(
                  '$year',
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A world's status, for a cover's corner: already in your sky.
class _WorldDot extends StatelessWidget {
  const _WorldDot({required this.status});
  final GameStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: status.color, shape: BoxShape.circle),
    child: Icon(status.icon, size: 13, color: AppColors.vacio),
  );
}
