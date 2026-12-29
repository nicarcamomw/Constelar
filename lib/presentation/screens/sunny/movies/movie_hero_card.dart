import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../domain/ambiente/ambiente.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/live_watch.dart';
import '../../../state/movie_providers.dart';
import '../../../state/search_history_providers.dart';
import '../../../widgets/explore/explore_parts.dart';
import '../../../widgets/hero_flight.dart';
import 'movie_grid.dart' show holdMovieResult;
import 'movie_quick_menu.dart' show showMovieQuickMenu;
import 'movie_visuals.dart';

/// Where [r] opens: its ficha, drawn at once from what's known here.
void openMovie(BuildContext context, WidgetRef ref, MovieResult r) {
  final owned = ref.read(ownedMovieProvider)(r);
  final id = owned?.id ?? Movie.idFor(r.id, series: r.isSeries);
  LandingGlow.takeOff(context);
  context.push('/pelicula/${Uri.encodeComponent(id)}', extra: r);
}

/// What a poster's long press says to a screen reader, as a list.
void movieMenu(
  BuildContext context,
  MovieResult r, {
  VoidCallback? onKept,
  VoidCallback? onAside,
}) {
  final box = context.findRenderObject() as RenderBox?;
  showMovieQuickMenu(
    context,
    r,
    at: box == null
        ? Offset.zero
        : box.localToGlobal(box.size.center(Offset.zero)),
    onKept: onKept,
    onAside: onAside,
  );
}

/// [r]'s poster, that flies to its ficha and back.
class FlyingPoster extends StatelessWidget {
  const FlyingPoster(this.r, this.id, {super.key, required this.width});
  final MovieResult r;
  final String id;
  final double width;

  @override
  Widget build(BuildContext context) => LandingGlow(
    tag: 'poster:$id',
    color: SunnyColors.sol,
    round: 0.08,
    child: Hero(
      tag: 'poster:$id',
      flightShuttleBuilder: flyFromBelow,
      child: MoviePoster(
        url: MovieResult.image(r.poster, 'w185'),
        title: r.title,
        width: width,
      ),
    ),
  );
}

/// A film or series on a wide card: Explorar's featured, Buscar's best find.
class MovieHeroCard extends ConsumerWidget {
  const MovieHeroCard(this.r, {super.key, this.onAside, this.onOpen});

  /// Where it can be put aside (Explorar): it was.
  final VoidCallback? onAside;

  /// Called as it's opened or kept (Buscar remembers the search then).
  final VoidCallback? onOpen;
  final MovieResult r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final owned = ref.watchLive(ownedMovieProvider.select((of) => of(r)));
    final rating = r.rating;
    final kind = r.isSeries ? l.movieSeriesBadge : l.movieMovieBadge;
    // About what it takes of the screen, here and in Explorar.
    final width = MediaQuery.sizeOf(context).width * 0.88;
    void open() {
      if (onOpen case final onOpen?) {
        rememberSeen(ref, Ambiente.sunny, SeenTitle.movie(r));
        onOpen();
      }
      openMovie(context, ref, r);
    }

    return ExploreHeroCard(
      art: MovieResult.image(
        r.backdrop,
        MovieResult.backdropSize(
          width * MediaQuery.devicePixelRatioOf(context),
        ),
      ),
      cover: FlyingPoster(
        r,
        owned?.id ?? Movie.idFor(r.id, series: r.isSeries),
        width: 58,
      ),
      title: r.title,
      mark: owned == null ? null : MovieStatusDot(status: owned.status),
      semantics: [
        r.title,
        kind,
        if (r.year != null) '${r.year}',
        if (rating != null && rating > 0) 'TMDB ${formatPercent(rating)}',
        if (owned != null) owned.status.label(l, series: r.isSeries),
      ].join(', '),
      hint: l.movieHoldToAdd,
      meta: movieMeta(l, r),
      colors: const [SunnyColors.arrebol, SunnyColors.ocaso],
      onTap: open,
      onLongPress: () =>
          movieMenu(context, r, onKept: onOpen, onAside: onAside),
      onHold: (from, finger) => holdMovieResult(
        context,
        ref,
        r,
        from: from,
        finger: finger,
        open: open,
        onKept: onOpen,
        onAside: onAside,
      ),
    );
  }
}

/// The kind, the year and the rating, under a large card's name.
List<Widget> movieMeta(AppLocalizations l, MovieResult r) => [
  ExploreMeta(
    r.isSeries ? l.movieSeriesBadge : l.movieMovieBadge,
    icon: r.isSeries ? Icons.live_tv_rounded : Icons.movie_rounded,
  ),
  if (releaseLine(r.year, r.releaseDate) case final line?) ExploreMeta(line),
  if (r.rating case final rating? when rating > 0)
    ExploreMeta(
      formatPercent(rating),
      icon: Icons.star_rounded,
      color: SunnyColors.sol,
    ),
];
