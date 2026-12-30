import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/library_providers.dart' show clockProvider;
import '../../../state/movie_providers.dart';
import '../../../widgets/bleed.dart';
import '../../../widgets/cover_tone.dart';
import '../../../widgets/glass/glass_controls.dart';
import '../../../widgets/hero_flight.dart';
import '../../../widgets/loading_block.dart';
import '../../../widgets/opens_at.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/settled_fade.dart';
import 'movie_visuals.dart';

/// Rows of titles on a movie's (or series') ficha: the rest of its sagas, and
/// what TMDB recommends after it.

const double _kTileWidth = 96;

/// What the rows [above] one hold, by their sagas: one poster flies once, so
/// a title already up there doesn't fly from here too.
Set<TitleRef> _shownIn(WidgetRef ref, List<String> above) => {
  for (final id in above)
    for (final r
        in ref.watch(movieSagaProvider(id)).value ?? const <MovieResult>[])
      r.ref,
};

/// "Saga Rocky", "Saga del Infinito · Marvel": its movies as they came out,
/// this one ringed among them, and how many are seen. Nothing when it holds
/// only this one, or none that a saga [above] doesn't.
class SagaRow extends ConsumerWidget {
  const SagaRow({
    super.key,
    required this.saga,
    required this.here,
    this.above = const [],
  });
  final MovieSaga saga;

  /// The movie whose ficha this is.
  final int here;

  /// Its sagas shown over this one.
  final List<String> above;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(movieSagaProvider(saga.id));
    final movies = async.value;
    final shown = _shownIn(ref, above);
    return _Arriving(
      loading: movies == null && async.isLoading,
      child:
          movies == null ||
              movies.length < 2 ||
              movies.every((r) => shown.contains(r.ref))
          ? null
          : _row(context, ref, movies, shown),
    );
  }

  Widget _row(
    BuildContext context,
    WidgetRef ref,
    List<MovieResult> movies,
    Set<TitleRef> shown,
  ) {
    final l = context.l;
    final owned = ref.watch(ownedMovieProvider);
    final now = ref.read(clockProvider)();
    // Only what's out counts: the ones to come can't be seen yet.
    final out = [
      for (final r in movies)
        if (switch (r.releaseDate) {
          final day? => !day.isAfter(now),
          null => r.year != null && r.year! <= now.year,
        })
          r,
    ];
    final seen = out.where((r) => owned(r)?.status.isSeen ?? false).length;
    return _TitlesRow(
      label: saga.name,
      trailing: out.isEmpty
          ? null
          : Text(
              l.movieSagaSeen(seen, out.length),
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaDim,
              ),
            ),
      titles: movies,
      startAt: math.max(0, movies.indexWhere((r) => r.id == here)),
      tile: (r) => _TitleTile(
        result: r,
        mine: owned(r),
        here: r.id == here,
        flies: !shown.contains(r.ref),
        detail: r.id == here
            ? l.movieSagaHere
            : [
                if (r.phase case final n?) l.movieSagaPhase(n),
                if (r.year case final y?) '$y',
              ].join(' · '),
      ),
    );
  }
}

/// "Si te gustó, mira": what TMDB recommends after it, and "Explorar" into
/// the Madriguera.
class RecommendedRow extends ConsumerWidget {
  const RecommendedRow({
    super.key,
    required this.title,
    required this.onExplore,
    this.above = const [],
  });
  final TitleRef title;

  /// Into the Madriguera from it.
  final VoidCallback onExplore;

  /// Its sagas, shown over this: those aren't recommended again.
  final List<String> above;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(movieSimilarProvider(title));
    final shown = _shownIn(ref, above);
    final list = [
      for (final r in async.value ?? const <MovieResult>[])
        if (!shown.contains(r.ref)) r,
    ];
    return _Arriving(
      loading: async.value == null && async.isLoading,
      child: list.isEmpty ? null : _row(context, ref, list),
    );
  }

  Widget _row(BuildContext context, WidgetRef ref, List<MovieResult> list) {
    // The ones already in your cine wear their status, as in the grids.
    final owned = ref.watch(ownedMovieProvider);
    return _TitlesRow(
      label: context.l.movieRecommended,
      trailing: Toned(
        SunnyColors.sol,
        builder: (context, tone) => TextButton.icon(
          onPressed: onExplore,
          icon: const Icon(Icons.hub_rounded, size: 18),
          label: Text(context.l.similarExplore),
          style: TextButton.styleFrom(foregroundColor: tone),
        ),
      ),
      titles: list,
      tile: (r) => _TitleTile(result: r, mine: owned(r), kind: true),
    );
  }
}

/// Its loading shape, then the titles fading in over it as the row takes
/// their height; folding away if there are none ([child] null).
class _Arriving extends StatelessWidget {
  const _Arriving({required this.loading, required this.child});
  final bool loading;
  final Widget? child;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: AppMotion.normal,
    curve: AppMotion.move,
    alignment: Alignment.topCenter,
    child: AnimatedSwitcher(
      transitionBuilder: SettledFade.switching,
      duration: AppMotion.normal,
      layoutBuilder: (current, previous) => Stack(
        // Each as wide as it'd be alone (not shrunk to its words).
        fit: StackFit.passthrough,
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      child: loading
          ? const Padding(
              key: ValueKey(#loading),
              padding: EdgeInsets.only(top: AppSpacing.xl),
              child: CoverRowSkeleton(tileWidth: _kTileWidth),
            )
          : child == null
          ? const SizedBox(key: ValueKey(#none), width: double.infinity)
          : Padding(
              key: const ValueKey(#list),
              padding: const EdgeInsets.only(top: AppSpacing.xl),
              child: child,
            ),
    ),
  );
}

class _TitlesRow extends StatelessWidget {
  const _TitlesRow({
    required this.label,
    required this.titles,
    required this.tile,
    this.trailing,
    this.startAt = 0,
  });
  final String label;
  final Widget? trailing;
  final List<MovieResult> titles;
  final Widget Function(MovieResult) tile;

  /// The title it opens on, a little in from the left (as far as it goes).
  final int startAt;

  Widget _list(ScrollController? controller) => ListView.separated(
    controller: controller,
    scrollDirection: Axis.horizontal,
    // The next screenful built ahead: its covers are on their way before
    // the row is swiped to them, sharp as they come into sight.
    scrollCacheExtent: const ScrollCacheExtent.viewport(1),
    padding: Bleed.padding,
    itemCount: titles.length,
    separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
    itemBuilder: (context, i) => tile(titles[i]),
  );

  @override
  Widget build(BuildContext context) {
    final letters = MediaQuery.textScalerOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(label, trailing: trailing, flush: true),
        const SizedBox(height: AppSpacing.sm),
        Bleed(
          // The poster, two lines of its name and one more, at any text size.
          height:
              _kTileWidth * 3 / 2 +
              AppSpacing.xs +
              letters.scale(AppFontSize.caption) * _nameHeight * 2 +
              letters.scale(AppFontSize.micro) * 1.6,
          // Its posters are the library's too: they fly only to and from
          // the ficha opened here, not as this one comes or goes.
          child: SettledFlights(
            child: startAt == 0
                ? _list(null)
                : OpensAt(
                    index: startAt,
                    count: titles.length,
                    tileWidth: _kTileWidth,
                    margin: AppSpacing.page,
                    builder: _list,
                  ),
          ),
        ),
      ],
    );
  }
}

const double _nameHeight = 1.3;

/// One title: its poster, wearing its status if it's in your cine, and its
/// name in two lines (a saga's all start alike). A tap opens its ficha.
class _TitleTile extends StatelessWidget {
  const _TitleTile({
    required this.result,
    required this.mine,
    this.here = false,
    this.flies = true,
    this.kind = false,
    this.detail,
  });
  final MovieResult result;
  final Movie? mine;

  /// The one whose ficha this is: ringed, and not opened again.
  final bool here;

  /// Whether its poster flies to its ficha: not when another row here has it.
  final bool flies;

  /// Whether it says if it's a movie or a series.
  final bool kind;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final id = mine?.id ?? Movie.idFor(r.id, series: r.isSeries);
    final poster = MoviePoster(
      url: MovieResult.image(r.poster, 'w185'),
      title: r.title,
      named: false,
      width: _kTileWidth,
    );
    final tile = SizedBox(
      width: _kTileWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              if (here)
                // No flight: the ficha's own poster has it.
                Toned(
                  SunnyColors.sol,
                  builder: (context, tone) => DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        // The poster's own corners.
                        _kTileWidth * 0.08,
                      ),
                      border: Border.all(color: tone, width: 2),
                    ),
                    child: poster,
                  ),
                )
              else
                HeroMode(
                  enabled: flies,
                  child: Hero(
                    tag: 'poster:$id',
                    flightShuttleBuilder: flyFromBelow,
                    child: poster,
                  ),
                ),
              if (mine case final mine?)
                Positioned(
                  top: 6,
                  right: 6,
                  child: MovieStatusDot(status: mine.status),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text.rich(
            TextSpan(
              children: [
                if (kind)
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: KindMark(series: r.isSeries),
                    ),
                  ),
                TextSpan(text: r.title),
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              weight: FontWeight.w600,
              height: _nameHeight,
            ),
          ),
          if (detail case final detail?)
            Toned(
              SunnyColors.sol,
              builder: (context, tone) => Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.ui(
                  size: AppFontSize.micro,
                  color: here ? tone : AppColors.lunaFaint,
                ),
              ),
            ),
        ],
      ),
    );
    if (here) return tile;
    // What TMDB already said of it goes along: its ficha is drawn whole at
    // once, its poster flying there and back, not a loading page first.
    return Pressable(
      radius: AppRadius.chip,
      onTap: () =>
          context.push('/pelicula/${Uri.encodeComponent(id)}', extra: r),
      child: tile,
    );
  }
}
