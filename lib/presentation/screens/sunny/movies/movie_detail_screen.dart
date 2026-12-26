import 'dart:math' as math;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../navigation/pop_if_shown.dart';
import '../../../../domain/logic/spoilers.dart';
import '../../../state/spoiler_providers.dart';
import '../../../widgets/boveda/keep_row.dart';
import '../../../widgets/sliver_fade.dart';
import '../../../widgets/unfold.dart';
import '../../../widgets/rolling_text.dart';
import '../../../widgets/spoiler_veil.dart';
import '../../../widgets/glow.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/movie_providers.dart';
import '../../../widgets/baked_backdrop.dart';
import '../../../widgets/capsule_card.dart';
import '../../../state/library_providers.dart' show clockProvider;
import '../../../widgets/glass/glass.dart';
import '../../../widgets/glass/glass_controls.dart';
import '../../../widgets/glass/top_notice.dart';
import '../../../widgets/glide_rating.dart';
import '../../../widgets/loading_block.dart';
import '../../../widgets/search/search_trouble_notice.dart';
import '../../../widgets/media_carousel.dart';
import '../../../widgets/game/game_visuals.dart'
    show HeroArt, WholeImage, decodeWidth;
import 'movie_grid.dart' show MakersLine;
import 'movie_library_screen.dart' show shelfTitle;
import 'movie_visuals.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/cover_tone.dart';
import '../../../widgets/share_card.dart';
import '../../../../domain/ambiente/ambiente.dart';
import '../../../widgets/ficha_header.dart';
import '../../../widgets/hero_flight.dart';
import '../../../widgets/arrive.dart';
import '../../bridge/bridge_cards.dart';
import '../../../widgets/bleed.dart';
import '../../../widgets/rating_card.dart';
import '../../../widgets/rating_icons.dart';
import '../../../widgets/glass/status_bar.dart';
import '../../../widgets/peek_art.dart';
import '../../../widgets/settled_fade.dart';
import '../../../widgets/open_link.dart';

/// One movie of the Controller's cinema, up close: status, rating,
/// viewings, review, and what TMDB knows about it.
class MovieDetailScreen extends ConsumerStatefulWidget {
  const MovieDetailScreen({super.key, required this.id, this.initial});

  final String id;

  /// What a search already knows of it (title, poster, year, summary): a
  /// title not yet kept is drawn from it at once, the rest filled in later.
  final MovieResult? initial;

  @override
  ConsumerState<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends ConsumerState<MovieDetailScreen> {
  var _filled = false;
  VoidCallback? _fill;

  /// While the page slides in, what TMDB sends waits: built then it would
  /// land on a frame of the opening and tear it. Once in, it shows.
  var _arrived = false;
  ModalRoute<Object?>? _route;
  VoidCallback? _stopWaiting;
  ({MovieResult? details, bool loading})? _held;

  /// The page as last drawn: handed back as is when nothing it shows
  /// changed, so a rebuild of this screen (the route settling, the phone
  /// re-reading the same title) costs nothing below it.
  _Body? _body;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_arrived) return;
    final route = ModalRoute.of(context);
    if (identical(route, _route)) return;
    _route = route;
    _stopWaiting?.call();
    _stopWaiting = waitForArrival(route, () {
      _stopWaiting = null;
      if (mounted) ArrivalLine.add(_arrive);
    });
    if (_stopWaiting == null) _arrived = true;
  }

  _Body _bodyFor(
    Movie? movie,
    MovieResult? details,
    bool loading,
    Object? failed,
  ) {
    final last = _body;
    if (last != null &&
        last.movie == movie &&
        identical(last.details, details) &&
        last.loading == loading &&
        identical(last.failed, failed)) {
      return last;
    }
    return _body = _Body(
      movie: movie,
      details: details,
      loading: loading,
      failed: failed,
    );
  }

  /// Whether its loading page showed: the page itself then fades in.
  var _waited = false;

  /// Whether a failure left from an earlier visit was looked for.
  var _checkedStale = false;

  /// What waited comes in: in line with the page's other late parts, a
  /// frame of its own.
  void _arrive() {
    if (mounted) setState(() => _arrived = true);
  }

  @override
  void dispose() {
    _stopWaiting?.call();
    ArrivalLine.remove(_arrive);
    if (_fill case final fill?) ArrivalLine.remove(fill);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(movieProvider(widget.id));
    // Until the phone answers for this one title, the library already in
    // memory knows it (or knows it isn't kept): the page is drawn whole
    // from its first frame, the poster flies in from the grid, and no
    // loading page of another shape flashes before it.
    final known = async.hasValue
        ? (movie: async.value)
        : ref.watch(
            moviesProvider.select(
              (all) => all.hasValue
                  ? (
                      movie: all.value!
                          .where((m) => m.id == widget.id)
                          .firstOrNull,
                    )
                  : null,
            ),
          );
    final movie = known?.movie;
    final ready = known != null;
    // Not in the cinema (opened from a related title): TMDB's own page.
    final title = movie?.ref ?? (ready ? movieRefFromId(widget.id) : null);
    final fetched = title == null
        ? null
        : ref.watch(movieDetailsProvider(title));
    var details =
        fetched?.value ?? (movie == null && ready ? widget.initial : null);
    var loading = fetched?.value == null && fetched?.isLoading == true;
    // TMDB couldn't be reached (and nothing was kept from before).
    final failed = fetched == null || fetched.isLoading || fetched.hasValue
        ? null
        : fetched.error;
    // A failure is remembered while the app is open: one from an earlier
    // visit (offline then, say) is tried again as the page opens, not
    // shown again as if for good.
    if (!_checkedStale && title != null) {
      _checkedStale = true;
      if (fetched?.hasError == true) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) ref.invalidate(movieDetailsProvider(title));
        });
      }
    }
    if (!_arrived) {
      // What there was as it started opening, until it's open.
      final held = _held ??= (details: details, loading: loading);
      details = held.details;
      loading = held.loading;
    }

    // A movie added from a list learns its runtime and director here, once
    // the page is in: kept mid-opening, every page showing the cinema
    // would be redrawn on one of its frames.
    if (details case final d?
        when _arrived &&
            !_filled &&
            movie != null &&
            movie.enrichedWith(d, DateTime.now()) != null) {
      _filled = true;
      // After the page's late parts have come in, each on its own frame:
      // its kept copy changing redraws what shows it, not on one of theirs.
      ArrivalLine.whenClear(
        _fill = () {
          if (mounted) ref.read(movieActionsProvider).fillIn(movie, d);
        },
      );
    }

    final name = movie?.title ?? details?.title;
    final poster = movie?.poster ?? details?.poster;
    // Nothing to draw it from yet: its loading page shows.
    if (movie == null &&
        details == null &&
        !(title != null && failed != null) &&
        (!ready || title != null)) {
      _waited = true;
    }
    return Scaffold(
      backgroundColor: SunnyColors.ocaso,
      // Two taps on the poster hide it for the still behind the page;
      // scrolled down, the poster goes up into the bar, beside the title.
      body: CoverTone(
        url: MovieResult.image(poster),
        ground: SunnyColors.ocaso,
        child: PeekScope(
          child: FichaScroll(
            reach: HeroArt.widthFor(context) * 1.5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (movie != null || details != null) ...[
                  MovieBackdrop(
                    url: movie?.backdropUrl ?? details?.backdropUrl,
                  ),
                  // After a loading page (opened knowing nothing of it): the
                  // page fades in over where that was, not cut to.
                  if (_waited) ...[
                    FadeInOnMount(
                      child: _bodyFor(movie, details, loading, failed),
                    ),
                    // The loading page fading out as it fades in: one into
                    // the other, no dark frame between.
                    const _Leaving(child: DetailSkeleton()),
                  ] else
                    _bodyFor(movie, details, loading, failed),
                ] else if (title != null && failed != null)
                  // Not in the cinema and TMDB not reachable: why, and a way to
                  // try again (by itself too, once the app comes back with
                  // internet), instead of saying it's gone.
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.page),
                      child: _DetailsTrouble(error: failed, title: title),
                    ),
                  )
                else if (!ready || title != null)
                  const DetailSkeleton()
                else
                  Center(
                    child: Text(
                      context.l.movieGone,
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  ),
                const TopScrim(color: SunnyColors.ocaso),
                FichaBar(
                  color: SunnyColors.ocaso,
                  ground: movie == null && details == null
                      ? null
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            MovieBackdrop(
                              url: movie?.backdropUrl ?? details?.backdropUrl,
                            ),
                            const TopScrim(color: SunnyColors.ocaso),
                          ],
                        ),
                  back: GlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: context.l.back,
                    onTap: () => Navigator.maybePop(context),
                  ),
                  title: name,
                  trailing: movie == null
                      ? null
                      : GlassIconButton(
                          icon: Icons.ios_share_rounded,
                          tooltip: context.l.shareCard,
                          onTap: () => _shareMovie(context, movie),
                        ),
                  thumb: name == null
                      ? null
                      : MoviePoster(
                          url: MovieResult.image(poster, 'w92'),
                          title: name,
                          width: 28,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The title as a card to share: its poster, its note and its review.
Future<void> _shareMovie(BuildContext context, Movie m) => showShareCard(
  context,
  ShareCardData(
    id: m.id,
    ambiente: Ambiente.sunny,
    title: m.title,
    cover: MovieResult.image(m.poster, 'w500'),
    line: [
      if (m.year != null) '${m.year}',
      if (m.directors.isNotEmpty) m.directors.first,
    ].join(' · '),
    status: m.status.label(context.l, series: m.isSeries),
    statusIcon: m.status.icon,
    statusColor: m.status.color,
    rating: m.rating,
    review: m.review,
  ),
);

/// [child] fading out once, from the moment it's made; then nothing.
class _Leaving extends StatelessWidget {
  const _Leaving({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 1, end: 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.normal,
    curve: AppMotion.exit,
    child: child,
    builder: (context, v, child) => v == 0
        ? const SizedBox.shrink()
        : IgnorePointer(
            child: Opacity(opacity: v, child: child),
          ),
  );
}

/// TMDB couldn't be reached for a title: why (no internet, too slow, its
/// server), and a way to try again; without internet it tries by itself
/// once the app comes back to the front.
class _DetailsTrouble extends ConsumerWidget {
  const _DetailsTrouble({required this.error, required this.title});

  final Object error;
  final TitleRef title;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SearchTroubleNotice(
    error: error,
    onRetry: () => ref.invalidate(movieDetailsProvider(title)),
    accent: SunnyColors.sol,
    unreachable: context.l.movieSearchUnreachable,
    notConnectedBody: context.l.movieSearchNotConnectedBody,
  );
}

/// The library id of a TMDB title ("tmdb:603", "tv:1399") back to it.
TitleRef? movieRefFromId(String id) {
  final at = id.indexOf(':');
  if (at < 0) return null;
  final n = int.tryParse(id.substring(at + 1));
  if (n == null) return null;
  return switch (id.substring(0, at)) {
    'tmdb' => (id: n, series: false),
    'tv' => (id: n, series: true),
    _ => null,
  };
}

/// The movie's own still, fading into the dusk behind everything.
class MovieBackdrop extends StatelessWidget {
  const MovieBackdrop({super.key, required this.url});
  final String? url;

  /// How tall the band behind the page's top is.
  static const height = 340.0;

  /// TMDB's stills are 16:9.
  static const _stillShape = 16 / 9;

  @override
  Widget build(BuildContext context) {
    // As sharp as the screen. The band is taller than a wide still's
    // shape, so the still is scaled to its height and its sides cut: what's
    // needed is the still's width at that height, not the screen's. Past
    // TMDB's w1280 that's its original (decoded down to just this).
    final width = MediaQuery.sizeOf(context).width;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final px = decodeWidth(
      math.max(width, height * _stillShape),
      dpr,
    ).clamp(128, 2560);
    final url = this.url?.replaceFirst(
      '/w780/',
      '/${MovieResult.backdropSize(px.toDouble())}/',
    );
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: height,
      child: IgnorePointer(
        child: url == null
            ? const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -1),
                    radius: 1.2,
                    colors: [Color(0x55FFB547), Colors.transparent],
                  ),
                ),
              )
            // In its own colors: darkened toward black for the words over
            // it, not see-through (the dusk behind would tint it warmer).
            // Only its fade at the foot lets the sky in.
            // The poster hidden (two taps on it): the still in its full
            // light, fading later.
            : PeekLit(
                lit: BakedBackdrop(
                  url: url,
                  large: true,
                  opacity: 1,
                  fadeFrom: 0.62,
                  decodeWidth: px,
                ),
                child: BakedBackdrop(
                  url: url,
                  // TMDB's smallest still, there almost at once: it stands
                  // in, softly, until the sharp one has come.
                  previewUrl: this.url?.replaceFirst('/w780/', '/w300/'),
                  large: true,
                  opacity: 0.94,
                  dim: 0.62,
                  brightest: BakedBackdrop.forWords,
                  fadeFrom: 0.35,
                  decodeWidth: px,
                ),
              ),
      ),
    );
  }
}

class _Body extends ConsumerStatefulWidget {
  const _Body({
    required this.movie,
    required this.details,
    this.loading = false,
    this.failed,
  }) : assert(movie != null || details != null);

  /// TMDB's part is still on its way: its shape stands in for it.
  final bool loading;

  /// Why TMDB's part couldn't come, if it couldn't.
  final Object? failed;

  /// Null for a title not in the cinema yet: shown from TMDB, with a way
  /// to keep it.
  final Movie? movie;
  final MovieResult? details;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  /// Each part as last made, and what it was made from: the same part is
  /// handed back while that is unchanged, so a change to the title kept
  /// (its runtime filled in, a status picked, a rating) rebuilds only what
  /// shows it, not the pictures, the cast and the rest of TMDB's part.
  final _made = <Object, (List<Object?>, Widget)>{};

  Widget _keep(Object part, List<Object?> from, Widget Function() make) {
    final had = _made[part];
    if (had != null && _same(had.$1, from)) return had.$2;
    // Keyed: what comes in above it (TMDB's part, landing late) moves it
    // down the list without its being made again.
    final made = KeyedSubtree(key: ValueKey(part), child: make());
    _made[part] = (from, made);
    return made;
  }

  /// Whether the page opened still waiting for TMDB: what comes with it
  /// then fades in where its loading shape was, instead of appearing.
  late final _openedWaiting = widget.loading;

  /// [child], keyed by [part]; fading in if it came late.
  Widget _late(Object part, Widget child) => _openedWaiting
      ? FadeInOnMount(key: ValueKey(part), child: child)
      : KeyedSubtree(key: ValueKey(part), child: child);

  /// How far apart the Controller's cards come in, kept.
  static const _cascade = Duration(milliseconds: 70);

  static bool _same(List<Object?> a, List<Object?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i]) && a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final details = widget.details;
    final loading = widget.loading;
    final failed = widget.failed;
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final actions = ref.read(movieActionsProvider);
    final m = movie;
    final d = details;
    final series = m?.isSeries ?? d!.isSeries;
    final id = m?.id ?? Movie.idFor(d!.id, series: series);
    final title = m?.title ?? d!.title;
    // TMDB's word where it has one: a title kept from a list knows less
    // of itself (one genre, no original title) than its own page says.
    final originalTitle = m?.originalTitle ?? d?.originalTitle;
    final year = m?.year ?? d?.year;
    final poster = m?.poster ?? d?.poster;
    final genres = d != null && d.genres.isNotEmpty
        ? d.genres
        : (m?.genres ?? const <String>[]);
    final runtime = m?.runtime ?? d?.runtime;
    final directors = m != null && m.directors.isNotEmpty
        ? m.directors
        : (d?.directors ?? const <String>[]);
    final imdbUrl = m?.imdbUrl ?? d?.imdbUrl;
    final seasons = m?.seasons ?? d?.seasons;
    final meta = [
      if (year != null) '$year',
      if (series && seasons != null) l.movieSeasons(seasons),
      if (runtime != null)
        series ? l.movieEpisodeRuntime(runtime) : formatRuntime(l, runtime),
    ].join(' · ');

    final posterWidth = HeroArt.widthFor(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final still = m?.backdrop ?? d?.backdrop;
    // Seen already: nothing left to spoil.
    final veil =
        ref.watch(spoilerGuardProvider) &&
            m?.status != MovieStatus.vista &&
            Spoilers.summaryTells(d?.summary)
        ? l.spoilerEnding
        : null;
    final children = <Widget>[
      // The poster whole and large, at its own shape; the title under it.
      // Two taps turn it into the title's still, and back.
      _keep(
        #poster,
        [id, poster, still, title, posterWidth, dpr],
        () => Center(
          child: ShrinkAway(
            child: Toned(
              SunnyColors.sol,
              builder: (context, tone) => PeekArt(
                still: switch (still) {
                  final path? => (px) => MovieResult.image(
                    path,
                    // TMDB's originals run to 4K: w1280 is all a phone shows.
                    MovieResult.backdropSize(math.min(px, 1280).toDouble()),
                  )!,
                  null => null,
                },
                glow: tone,
                child: Hero(
                  tag: 'poster:$id',
                  flightShuttleBuilder: flyFromBelow,
                  child: HeroArt(
                    url: MovieResult.image(
                      poster,
                      MovieResult.posterSize(
                        HeroArt.widthFor(context) *
                            MediaQuery.devicePixelRatioOf(context),
                      ),
                    ),
                    thumb: MovieResult.image(poster),
                    width: HeroArt.widthFor(context),
                    aspect: 2 / 3,
                    glow: tone.withValues(alpha: 0.35),
                    fallback: MoviePoster(
                      url: null,
                      title: title,
                      width: HeroArt.widthFor(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.xl),
      // Under the poster, centered on it as a world's ficha.
      // What TMDB adds to it (the original title, IMDb, who made it) comes
      // in growing it, not pushing the page down at once.
      AnimatedSize(
        key: const ValueKey(#header),
        duration: AppMotion.normal,
        curve: AppMotion.move,
        alignment: Alignment.topCenter,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppFonts.display(size: AppFontSize.headline),
                  ),
                  if (originalTitle != null && originalTitle != title)
                    Text(
                      originalTitle,
                      textAlign: TextAlign.center,
                      style: AppFonts.ui(color: AppColors.lunaFaint),
                    ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      meta,
                      textAlign: TextAlign.center,
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  ],
                  if (directors.isNotEmpty)
                    MakersLine(
                      series: series,
                      names: directors,
                      makers: d?.makers ?? const [],
                    ),
                  if (series)
                    if (d?.nextAir case final next?
                        when !next.isBefore(DateUtils.dateOnly(DateTime.now())))
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Toned(
                          SunnyColors.sol,
                          builder: (context, tone) => Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.event_rounded, size: 15, color: tone),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  l.estrenoNextEpisode(formatDay(next)),
                                  style: AppFonts.ui(color: tone),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  const SizedBox(height: AppSpacing.sm),
                  if (d?.imdbRating != null || imdbUrl != null)
                    _late(
                      #imdb,
                      _ImdbLine(
                        rating: d?.imdbRating,
                        votes: d?.imdbVotes,
                        url: imdbUrl,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      if (genres.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.lg),
        Toned(
          SunnyColors.sol,
          key: const ValueKey(#genres),
          builder: (context, tone) => Text(
            genres.map((g) => movieGenreName(l, g)).join(' · '),
            textAlign: TextAlign.center,
            style: AppFonts.label(color: tone),
          ),
        ),
      ],
      const SizedBox(height: AppSpacing.lg),
      // Its choices act on the title as it is now: made again when it
      // changes (or, not kept, when TMDB's answer does).
      _keep(
        #status,
        [m, if (m == null) d, series, l],
        () => Builder(
          builder: (context) {
            final choices = [
              for (final s
                  in series ? MovieStatus.forSeries : MovieStatus.forMovies)
                // Dropping is only for a title already kept.
                if (m != null || s != MovieStatus.abandonada) s,
            ];
            return StatusBar(
              options: [
                for (final s in choices)
                  (
                    icon: s.icon,
                    // Its name as it'll stay once kept ("Vista"), so the
                    // first touch changes nothing but the light.
                    label: s.label(l, series: series),
                    color: s.color,
                  ),
              ],
              selected: m == null ? null : choices.indexOf(m.status),
              // Kept: beside it, the way to take it out of its state, the
              // page staying, clean.
              onRemove: m == null ? null : () => _retire(context, ref, m),
              removeLabel: m == null
                  ? null
                  : l.retireFrom(shelfTitle(l, m.status)),
              onPick: (i) {
                final s = choices[i];
                if (m != null) {
                  actions.setStatus(m, s);
                } else {
                  // Kept: this same page turns into its full ficha, which
                  // says so: no notice over its top (and its way back).
                  actions.add(d!, s);
                }
              },
            );
          },
        ),
      ),
      // Seen: its note opens right under, to give it while it's fresh.
      _keep(#seenRating, [m], () => _SeenRating(movie: m)),
      if (loading) ...[
        const SizedBox(height: AppSpacing.xl),
        // The summary already shows (from the search): only the trailers'.
        if (d?.summary != null)
          const LoadingBlock(height: 180, radius: 16)
        else
          const SummarySkeleton(),
      ],
      // TMDB's part couldn't come: why, and a way to try again.
      if (failed case final e? when d == null && m?.ref != null) ...[
        const SizedBox(height: AppSpacing.xl),
        _DetailsTrouble(error: e, title: m!.ref!),
      ],
      // Trailers and stills, then what it's about: in the app's language.
      if (d != null && (d.videos.isNotEmpty || d.images.isNotEmpty)) ...[
        const SizedBox(height: AppSpacing.xl),
        // Its pictures wait for the page to finish opening; each fades
        // in on its own as it comes.
        _keep(
          #pictures,
          [d.videos, d.images],
          () => AfterArrival(
            placeholder: const MediaCarouselSkeleton(),
            child: Toned(
              SunnyColors.sol,
              builder: (context, tone) => MediaCarousel(
                accent: tone,
                videos: d.videos,
                images: [
                  for (final p in d.images)
                    (
                      thumb: MovieResult.image(p, 'w780')!,
                      full: MovieResult.image(p, 'w1280')!,
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
      if (d?.tagline != null || d?.summary != null) ...[
        const SizedBox(height: AppSpacing.xl),
        _late(#summaryLabel, SectionLabel(l.summaryTitle)),
        if (d?.tagline != null)
          _late(
            #tagline,
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                '“${d!.tagline}”',
                style: AppFonts.ui(
                  size: AppFontSize.title,
                  color: SunnyColors.alba,
                  height: 1.4,
                ),
              ),
            ),
          ),
        if (d?.summary case final summary?)
          _keep(
            #summary,
            [summary, veil],
            () => _late(
              #summaryText,
              Toned(
                SunnyColors.sol,
                builder: (context, tone) =>
                    SummaryText(summary, accent: tone, veil: veil),
              ),
            ),
          ),
      ],
      // The Controller's own part: unfolding when the title is kept (one
      // card after another), folding away when it's retired. Seen, the
      // note goes up under the status: this one folds as that one opens,
      // so what's between them moves and nothing under them jumps.
      const SizedBox(height: AppSpacing.lg - AppSpacing.md),
      _keep(
        #rating,
        [m],
        () => Unfold(
          open: m != null && m.status != MovieStatus.vista,
          child: m == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: _RatingCard(movie: m),
                ),
        ),
      ),
      _keep(
        #seen,
        [m],
        () => Unfold(
          open: m != null,
          delay: _cascade,
          child: m == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: m.isSeries
                      ? _EpisodesCard(movie: m)
                      : _ViewingsCard(movie: m),
                ),
        ),
      ),
      // A series seen whole: each time it was, as a movie's.
      _keep(
        #seenWhole,
        [m],
        () => Unfold(
          open: m != null && m.isSeries && m.status.isSeen,
          delay: _cascade,
          child: m == null || !m.isSeries
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: _ViewingsCard(movie: m),
                ),
        ),
      ),
      _keep(
        #review,
        [m],
        () => Unfold(
          open: m != null,
          delay: _cascade * 2,
          child: m == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: _ReviewCard(movie: m),
                ),
        ),
      ),
      _keep(
        #boveda,
        [m?.id],
        () => Unfold(
          open: m != null,
          delay: _cascade * 3,
          child: m == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Toned(
                    SunnyColors.sol,
                    builder: (context, tone) => KeepRow(
                      id: m.id,
                      ambiente: Ambiente.sunny,
                      color: tone,
                    ),
                  ),
                ),
        ),
      ),
      // Seen: the world it was born in, right away (and further down
      // otherwise); one folds as the other opens.
      if (m?.ref ?? d?.ref case final t?)
        Unfold(
          key: const ValueKey(#originalsSeen),
          open: m?.status == MovieStatus.vista,
          child: OriginalsCard(
            title: t,
            seen: true,
            margin: const EdgeInsets.only(top: AppSpacing.md),
          ),
        ),
      if (series && (d?.seasonList.isNotEmpty ?? false)) ...[
        const SizedBox(height: AppSpacing.xl),
        // Each section that comes with TMDB's answer on a frame of its own
        // (after the pictures, before the cast): not all on the one it
        // arrives.
        AfterArrival(
          placeholder: const LoadingBlock(height: 120, radius: 16),
          child: _Seasons(series: d!, seasons: d.seasonList, movie: m),
        ),
      ],
      // What's expected of it, closed until it's seen. Under the
      // episodes: marking one keeps the series, and what unfolds over them
      // moves them from under the finger.
      _keep(
        #capsule,
        [m],
        () => Unfold(
          open:
              m != null &&
              (m.capsule != null ||
                  m.status == MovieStatus.porVer ||
                  m.status == MovieStatus.viendo),
          child: m == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Toned(
                    SunnyColors.sol,
                    builder: (context, tone) => CapsuleCard(
                      capsule: m.capsule,
                      open: m.status.isSeen,
                      title: m.title,
                      ambiente: Ambiente.sunny,
                      color: tone,
                      now: ref.read(clockProvider),
                      onChanged: (c) => actions.keepCapsule(m, c),
                    ),
                  ),
                ),
        ),
      ),
      if (d?.watch case final watch? when !watch.isEmpty) ...[
        const SizedBox(height: AppSpacing.xl),
        SectionLabel(l.movieWhereToWatch, key: const ValueKey(#watchLabel)),
        const SizedBox(height: AppSpacing.xs),
        _keep(
          #watch,
          [watch],
          () => AfterArrival(
            placeholder: const LoadingBlock(height: 72, radius: 16),
            child: WatchSection(watch: watch),
          ),
        ),
      ],
      if (d != null && d.cast.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xl),
        SectionLabel(l.movieCast, key: const ValueKey(#castLabel)),
        const SizedBox(height: AppSpacing.sm),
        _keep(
          #cast,
          [d.cast],
          () => AfterArrival(
            placeholder: const SizedBox(height: _Cast.height),
            child: _Cast(cast: d.cast),
          ),
        ),
      ],
      if (m?.ref ?? d?.ref case final t?)
        Unfold(
          key: const ValueKey(#originals),
          open: m?.status != MovieStatus.vista,
          child: OriginalsCard(
            title: t,
            margin: const EdgeInsets.only(top: AppSpacing.xl),
          ),
        ),
      if (m?.ref ?? d?.ref case final t?)
        _keep(
          #recommended,
          [t, m == null],
          () => _Recommended(
            title: t,
            onExplore: () => context.push('/madriguera', extra: m ?? d),
          ),
        ),
      const SizedBox(height: AppSpacing.xxl),
      const SizedBox(height: AppSpacing.sm),
      Text(
        l.movieCredits,
        key: const ValueKey(#credits),
        textAlign: TextAlign.center,
        style: AppFonts.ui(size: AppFontSize.micro, color: AppColors.lunaFaint),
      ),
    ];
    return AheadOfScroll(
      builder: (context, ahead) => ListView(
        scrollCacheExtent: ahead,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          // Just under the back button, as a game's ficha; the poster and
          // the title start on one line.
          top + 72,
          AppSpacing.page,
          bottom + AppSpacing.xxl,
        ),
        children: children,
      ),
    );
  }
}

/// The square beside the status: retire the title from it. It leaves the
/// cinema with an undo; one from TMDB stays in sight, clean, to be kept
/// again from the same page, and one added by hand has nothing left to
/// show, so the page goes.
Future<void> _retire(BuildContext context, WidgetRef ref, Movie movie) async {
  final l = context.l;
  HapticFeedback.selectionClick();
  final actions = ref.read(movieActionsProvider);
  // Kept before anything goes: the notice shows over whatever is there.
  final overlay = Overlay.of(context, rootOverlay: true);
  await actions.delete(movie);
  if (!context.mounted) return;
  if (movieRefFromId(movie.id) == null) popIfShown(context);
  showTopNotice(
    overlay,
    duration: const Duration(seconds: 5),
    tint: SunnyColors.sol,
    ground: SunnyColors.penumbra,
    content: Row(
      children: [
        Expanded(
          child: Text(
            l.movieDeleted(movie.title),
            style: AppFonts.ui(size: AppFontSize.bodyLg),
          ),
        ),
        TextButton(
          onPressed: () {
            hideTopNotice();
            actions.restore(movie);
          },
          style: TextButton.styleFrom(foregroundColor: SunnyColors.sol),
          child: Text(
            l.movieUndo,
            style: AppFonts.ui(
              size: AppFontSize.bodyLg,
              weight: FontWeight.w700,
              color: SunnyColors.sol,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ImdbLine extends StatelessWidget {
  const _ImdbLine({this.rating, this.votes, this.url});
  final double? rating;
  final int? votes;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (rating != null) ImdbBadge(rating: rating!),
        if (votes != null)
          Text(
            l.movieImdbVotes(
              formatVotes(votes!, decimal: decimalMark(context)),
            ),
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaFaint,
            ),
          ),
        if (url != null)
          Pressable(
            radius: 8,
            onTap: () => openLink(context, url!),
            child: IconLabel(
              l.movieImdbOpen,
              icon: Icons.north_east_rounded,
              color: const Color(0xFFF5C518),
            ),
          ),
      ],
    );
  }
}

/// The note, under the status: it unfolds when the title is marked seen
/// and folds away if it stops being. A title that opens already seen shows
/// it at once.
class _SeenRating extends StatelessWidget {
  const _SeenRating({required this.movie});
  final Movie? movie;

  @override
  Widget build(BuildContext context) {
    final m = movie;
    return Unfold(
      open: m?.status == MovieStatus.vista,
      child: m == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: _RatingCard(movie: m),
            ),
    );
  }
}

class _RatingCard extends ConsumerWidget {
  const _RatingCard({required this.movie});
  final Movie movie;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RatingCard(
    label: context.l.movieYourRating,
    rating: movie.rating,
    color: SunnyColors.sol,
    child: GlideRating(
      value: movie.rating,
      onChanged: (r) => ref.read(movieActionsProvider).rate(movie, r),
      lit: Icons.wb_sunny_rounded,
      off: Icons.wb_sunny_outlined,
      color: SunnyColors.sol,
      label: (r) => context.l.sunsA11y(ratingText(context, r)),
      spin: 0.125,
    ),
  );
}

/// A series, episode by episode: how far along, +1, or straight to a number.
class _EpisodesCard extends ConsumerWidget {
  const _EpisodesCard({required this.movie});
  final Movie movie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final actions = ref.read(movieActionsProvider);
    final total = movie.episodes;
    final seen = movie.episodesSeen;
    final done = total != null && seen >= total;
    return GlassCard(
      tint: CoverTone.of(context, SunnyColors.sol),
      glow: movie.status.isSeen ? 0.25 : 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.movieEpisodesTitle.toUpperCase(),
                      style: AppFonts.label(),
                    ),
                    const SizedBox(height: 2),
                    Pressable(
                      radius: 8,
                      onTap: () => _pick(context, actions),
                      child: RollingText(
                        total == null
                            ? l.movieEpisodesSeenOpen(seen)
                            : l.movieEpisodesSeen(seen, total),
                        value: seen,
                        style: AppFonts.ui(
                          size: AppFontSize.title,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // One back: there once one is seen, making its room.
              AnimatedSize(
                duration: AppMotion.normal,
                curve: AppMotion.move,
                child: AnimatedSwitcher(
                  duration: AppMotion.fast,
                  transitionBuilder: (child, a) => SettledFade(
                    opacity: a,
                    child: ScaleTransition(scale: a, child: child),
                  ),
                  child: seen > 0
                      ? IconButton(
                          key: const ValueKey(#back),
                          tooltip: l.movieEpisodeBack,
                          onPressed: () => actions.stepEpisodes(movie.id, -1),
                          icon: const Icon(
                            Icons.remove_rounded,
                            color: AppColors.lunaFaint,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              SunButton(
                // Its "+1" says it: no plus beside it.
                label: l.movieEpisodeNext,
                color: CoverTone.of(context, SunnyColors.sol),
                onPressed: done
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        actions.stepEpisodes(movie.id, 1);
                      },
              ),
            ],
          ),
          if (movie.seriesProgress case final p?) ...[
            const SizedBox(height: AppSpacing.md),
            GlowProgress(
              value: p,
              color: CoverTone.of(context, SunnyColors.sol),
              height: 5,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pick(BuildContext context, MovieActions actions) async {
    final n = await showGlassSheet<int>(
      context,
      builder: (_) => _EpisodesSheet(movie: movie),
    );
    if (n != null) await actions.setEpisodes(movie, n);
  }
}

/// How many episodes are seen, written: it owns its field, so it lives
/// exactly as long as the sheet.
class _EpisodesSheet extends StatefulWidget {
  const _EpisodesSheet({required this.movie});
  final Movie movie;

  @override
  State<_EpisodesSheet> createState() => _EpisodesSheetState();
}

class _EpisodesSheetState extends State<_EpisodesSheet> {
  late final _count = TextEditingController(
    text: '${widget.movie.episodesSeen}',
  );

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, int.tryParse(_count.text));

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final total = widget.movie.episodes;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.movieEpisodesSet,
            style: AppFonts.ui(
              size: AppFontSize.titleLg,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          GlassTextField(
            controller: _count,
            autofocus: true,
            icon: MovieStatus.viendo.icon,
            keyboardType: TextInputType.number,
            suffix: total == null
                ? null
                : Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.lg),
                      child: Text(
                        '/ $total',
                        style: AppFonts.ui(color: AppColors.lunaDim),
                      ),
                    ),
                  ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: AppSpacing.xl),
          Center(
            child: SunButton(label: l.save, onPressed: _save),
          ),
        ],
      ),
    );
  }
}

/// A series' seasons, one at a time: its episodes with their names, day
/// and length. A tap marks it seen up to that episode (or unmarks from
/// there), and a season can be marked whole; the progress is one count
/// across the seasons, in order. A series not kept yet is kept as Viendo
/// at the first mark.
class _Seasons extends ConsumerStatefulWidget {
  const _Seasons({required this.series, required this.seasons, this.movie});

  /// The series, as TMDB tells it.
  final MovieResult series;
  final List<SeasonInfo> seasons;

  /// Kept in the cinema (null: not yet).
  final Movie? movie;

  int get id => series.id;

  @override
  ConsumerState<_Seasons> createState() => _SeasonsState();
}

class _SeasonsState extends ConsumerState<_Seasons> {
  int? _picked;

  /// The chip of the season in sight, to bring it to the middle.
  final _chosenChip = GlobalKey();

  /// The last season whose episodes came, shown while another comes.
  ({int season, List<EpisodeInfo> episodes})? _held;

  @override
  void initState() {
    super.initState();
    // The season to see next may be far along the row: in sight at once.
    WidgetsBinding.instance.addPostFrameCallback((_) => _center(false));
  }

  final _chips = ScrollController();

  @override
  void dispose() {
    _chips.dispose();
    super.dispose();
  }

  /// The chosen season's chip to the middle of its row: that row alone
  /// moves, not the page.
  void _center(bool glide) {
    final chip = _chosenChip.currentContext;
    if (chip == null || !chip.mounted || !_chips.hasClients) return;
    final box = chip.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;
    final p = _chips.position;
    final to = viewport
        .getOffsetToReveal(box, 0.5)
        .offset
        .clamp(p.minScrollExtent, p.maxScrollExtent);
    if (glide) {
      _chips.animateTo(to, duration: AppMotion.normal, curve: AppMotion.move);
    } else {
      _chips.jumpTo(to);
    }
  }

  void _pick(int number) {
    setState(() => _picked = number);
    WidgetsBinding.instance.addPostFrameCallback((_) => _center(true));
  }

  /// The episodes of [season], or while they come those of the season
  /// before, dimmed; its loading shape only if none came yet.
  Widget _episodes(
    BuildContext context,
    SeasonInfo season,
    AsyncValue<List<EpisodeInfo>> async,
    int seen,
    bool guard,
  ) {
    final l = context.l;
    if (async case AsyncData(:final value) when value.isNotEmpty) {
      _held = (season: season.number, episodes: value);
    }
    final held = _held;
    final here = held != null && held.season == season.number;
    if (!here && (async.hasError || async.hasValue)) {
      return ListTile(
        key: const ValueKey(#failed),
        leading: const Icon(
          Icons.cloud_off_rounded,
          color: AppColors.lunaFaint,
        ),
        title: Text(
          l.seasonsFailed,
          style: AppFonts.ui(color: AppColors.lunaDim),
        ),
        onTap: () => ref.invalidate(
          movieSeasonProvider((id: widget.id, season: season.number)),
        ),
      );
    }
    if (held == null) {
      return const Padding(
        key: ValueKey(#loading),
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            RowSkeleton(height: 74),
            SizedBox(height: AppSpacing.md),
            RowSkeleton(height: 74),
            SizedBox(height: AppSpacing.md),
            RowSkeleton(height: 74),
          ],
        ),
      );
    }
    final shown = widget.seasons.firstWhere(
      (s) => s.number == held.season,
      orElse: () => season,
    );
    final offset = _before(shown);
    final all = held.episodes;
    final (from, to) = _window(held.season, all.length, seen - offset);
    return AnimatedOpacity(
      key: ValueKey(held.season),
      opacity: here ? 1 : 0.4,
      duration: AppMotion.fast,
      child: IgnorePointer(
        ignoring: !here,
        child: Column(
          children: [
            if (from > 0)
              _MoreEpisodes(
                label: l.episodesEarlier(math.min(from, _step)),
                icon: Icons.expand_less_rounded,
                onTap: () => setState(
                  () => _windows[held.season] = (math.max(0, from - _step), to),
                ),
              ),
            // Counted by its place in the season, not by its number: some
            // series (long anime above all) number theirs on from the
            // season before, and season two opens with episode 62.
            for (var i = from; i < to; i++)
              if ((all[i], offset + i + 1) case (final e, final at))
                _EpisodeRow(
                  key: ValueKey('${held.season}-${e.number}'),
                  episode: e,
                  seen: at <= seen,
                  veiled: guard && Spoilers.episodeHidden(at: at, seen: seen),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _mark(at <= seen ? at - 1 : at);
                  },
                ),
            if (to < all.length)
              _MoreEpisodes(
                label: l.episodesMore(math.min(all.length - to, _step)),
                icon: Icons.expand_more_rounded,
                onTap: () => setState(
                  () => _windows[held.season] = (
                    from,
                    math.min(all.length, to + _step),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// A long season shows a stretch of its episodes at a time (each one a
  /// picture and lines of text: a hundred at once would weigh on every
  /// frame of the scroll), around the next one to see; more come in on a
  /// touch, before or after.
  static const _span = 12;
  static const _step = 20;

  /// The stretch shown of each season: where it started, then as moved.
  final _windows = <int, (int, int)>{};

  /// Which of a season's [count] episodes show: from the one before the
  /// next to see ([next], counted in this season), [_span] of them; all
  /// of a short season.
  (int, int) _window(int season, int count, int next) {
    if (count <= _span + 4) return (0, count);
    // Fixed once worked out: marking an episode doesn't slide the list
    // under the finger.
    final (from, to) = _windows.putIfAbsent(season, () => _start(count, next));
    return (from.clamp(0, count), to.clamp(0, count));
  }

  (int, int) _start(int count, int next) {
    final from = (next - 1).clamp(0, math.max(0, count - _span)).toInt();
    return (from, math.min(count, from + _span));
  }

  /// Marks the series seen up to [count] episodes, keeping it first if
  /// it isn't kept yet.
  Future<void> _mark(int count) async {
    final actions = ref.read(movieActionsProvider);
    final m = widget.movie;
    if (m != null) {
      await actions.setEpisodes(m, count);
      return;
    }
    await actions.startSeries(widget.series, count);
    if (mounted) {
      showSunnySnack(
        context,
        context.l.seriesKeptWatching,
        icon: MovieStatus.viendo.icon,
      );
    }
  }

  /// Episodes in the seasons before [season].
  int _before(SeasonInfo season) => widget.seasons
      .where((s) => s.number < season.number)
      .fold(0, (sum, s) => sum + s.episodes);

  /// Where the next episode to see is (the first season if none seen).
  SeasonInfo get _current {
    final seen = widget.movie?.episodesSeen ?? 0;
    for (final s in widget.seasons) {
      if (seen < _before(s) + s.episodes) return s;
    }
    return widget.seasons.last;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final season = widget.seasons.firstWhere(
      (s) => s.number == _picked,
      orElse: () => _current,
    );
    final offset = _before(season);
    final m = widget.movie;
    final seen = m?.episodesSeen ?? 0;
    final async = ref.watch(
      movieSeasonProvider((id: widget.id, season: season.number)),
    );
    final guard = ref.watch(spoilerGuardProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l.seasonsTitle),
        const SizedBox(height: AppSpacing.xs),
        // All of them in a row (a series has tens at most), the one in
        // sight brought to the middle.
        Bleed(
          height: 40,
          child: SingleChildScrollView(
            controller: _chips,
            scrollDirection: Axis.horizontal,
            padding: Bleed.padding,
            child: Row(
              children: [
                for (final (i, s) in widget.seasons.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  KeyedSubtree(
                    key: s.number == season.number ? _chosenChip : null,
                    child: GlassChip(
                      label: l.seasonShort(s.number),
                      // A season seen whole wears a check.
                      icon: m != null && seen >= _before(s) + s.episodes
                          ? Icons.check_rounded
                          : null,
                      color: CoverTone.of(context, SunnyColors.sol),
                      selected: s.number == season.number,
                      onTap: () => _pick(s.number),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: Text(
                [
                  season.name ?? l.seasonShort(season.number),
                  l.movieEpisodes(season.episodes),
                  if (season.airDate != null) '${season.airDate!.year}',
                ].join(' · '),
                style: AppFonts.ui(color: AppColors.lunaDim),
              ),
            ),
            if (season.episodes > 0)
              _WholeSeason(
                whole: m != null && seen >= offset + season.episodes,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  final whole = m != null && seen >= offset + season.episodes;
                  // Seen whole: back to its start; otherwise up to its end.
                  _mark(whole ? offset : offset + season.episodes);
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          // Another season: the one before stays, dimmed, until this one
          // comes, then one fades into the other as the card takes its
          // height; no blank between them.
          child: AnimatedSize(
            duration: AppMotion.normal,
            curve: AppMotion.move,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: AppMotion.normal,
              switchInCurve: AppMotion.enter,
              switchOutCurve: AppMotion.exit,
              layoutBuilder: (current, previous) => Stack(
                fit: StackFit.passthrough,
                alignment: Alignment.topCenter,
                children: [...previous, ?current],
              ),
              child: _episodes(context, season, async, seen, guard),
            ),
          ),
        ),
      ],
    );
  }
}

/// "See 20 more" under (or over) a long season's stretch of episodes.
class _MoreEpisodes extends StatelessWidget {
  const _MoreEpisodes({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Pressable(
      radius: 12,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: CoverTone.of(context, SunnyColors.sol)),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                weight: FontWeight.w600,
                color: CoverTone.of(context, SunnyColors.sol),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// "Mark the season seen", or (seen whole) a check that takes it back.
class _WholeSeason extends StatelessWidget {
  const _WholeSeason({required this.whole, required this.onTap});
  final bool whole;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Semantics(
      button: true,
      checked: whole,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            color: whole
                ? CoverTone.of(context, SunnyColors.sol).withValues(alpha: 0.18)
                : Colors.transparent,
            border: Border.all(
              color: CoverTone.of(
                context,
                SunnyColors.sol,
              ).withValues(alpha: whole ? 0.7 : 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                whole ? Icons.check_circle_rounded : Icons.done_all_rounded,
                size: 16,
                color: CoverTone.of(context, SunnyColors.sol),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                whole ? l.seasonSeenWhole : l.seasonMarkWhole,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  weight: FontWeight.w600,
                  color: CoverTone.of(context, SunnyColors.sol),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EpisodeRow extends StatefulWidget {
  const _EpisodeRow({
    super.key,
    required this.episode,
    this.seen,
    this.veiled = false,
    this.onTap,
  });

  final EpisodeInfo episode;

  /// Null outside the Controller's cinema: nothing to mark.
  final bool? seen;

  /// Not seen yet: its picture and summary under a veil (its title too,
  /// when it seems to give it away), until a touch lifts it.
  final bool veiled;
  final VoidCallback? onTap;

  static const _width = 132.0;
  static const _height = _width * 9 / 16;

  @override
  State<_EpisodeRow> createState() => _EpisodeRowState();
}

class _EpisodeRowState extends State<_EpisodeRow> {
  var _shown = false;

  void _reveal() {
    HapticFeedback.selectionClick();
    setState(() => _shown = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final e = widget.episode;
    final seen = widget.seen;
    final onTap = widget.onTap;
    const width = _EpisodeRow._width;
    const height = _EpisodeRow._height;
    final done = seen ?? false;
    final veiled = widget.veiled && !_shown;
    final titleTells = veiled && Spoilers.titleTells(e.name);
    final overview = e.overview?.trim() ?? '';
    final caption = [
      if (e.airDate != null) formatDay(e.airDate!),
      if (e.runtime != null) formatRuntime(l, e.runtime!),
    ].join(' · ');
    final still = MovieResult.image(e.still, 'w300');
    return Semantics(
      button: onTap != null,
      checked: seen,
      hint: seen == null ? null : (done ? l.episodeUnmark : l.episodeMarkUpTo),
      child: Pressable(
        radius: 12,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The episode's own picture, in a little box: its number on
              // it, and a sun's check once it's seen.
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: width,
                  height: height,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (still == null)
                        const _NoStill()
                      else
                        _VeiledStill(
                          veiled: veiled,
                          url: still,
                          child: WholeImage(
                            url: still,
                            width: width,
                            height: height,
                            placeholder: const LoadingBlock(radius: 0),
                            error: const _NoStill(),
                          ),
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0.45, 1],
                            colors: [Color(0x00000000), Color(0xB3000000)],
                          ),
                        ),
                      ),
                      // Seen: it dims, softly, as its check comes in.
                      IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: done ? 1 : 0,
                          duration: AppMotion.normal,
                          curve: AppMotion.enter,
                          child: ColoredBox(
                            color: SunnyColors.ocaso.withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        bottom: 5,
                        child: Text(
                          l.episodeShort(e.number),
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (seen != null)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: AnimatedSwitcher(
                            duration: AppMotion.fast,
                            transitionBuilder: (child, a) =>
                                ScaleTransition(scale: a, child: child),
                            child: GlowIcon(
                              done
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              key: ValueKey(done),
                              size: 22,
                              color: done
                                  ? CoverTone.of(context, SunnyColors.sol)
                                  : Colors.white70,
                              glow: const Color(0x99000000),
                              blur: 6,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // A title that gives it away waits as "Episode 7".
                    // Seen, it and its line change color softly.
                    AnimatedDefaultTextStyle(
                      duration: AppMotion.normal,
                      style: AppFonts.ui(
                        weight: FontWeight.w600,
                        color: done ? AppColors.lunaDim : AppColors.luna,
                      ),
                      child: Text(
                        titleTells
                            ? l.episodeFallback(e.number)
                            : e.name ?? l.episodeFallback(e.number),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (caption.isNotEmpty)
                      AnimatedDefaultTextStyle(
                        duration: AppMotion.normal,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: done
                              ? CoverTone.of(context, SunnyColors.sol)
                              : AppColors.lunaFaint,
                        ),
                        child: Text(caption),
                      ),
                    if (overview.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      SpoilerVeil(
                        veiled: widget.veiled,
                        label: l.spoilerNotSeen,
                        accent: CoverTone.of(context, SunnyColors.sol),
                        compact: true,
                        onReveal: _reveal,
                        child: Text(
                          overview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            color: AppColors.lunaFaint,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ] else if (veiled && titleTells) ...[
                      // No summary to lift: the title's own veil.
                      const SizedBox(height: 4),
                      SpoilerVeil(
                        veiled: true,
                        label: l.spoilerNotSeen,
                        accent: CoverTone.of(context, SunnyColors.sol),
                        compact: true,
                        onReveal: _reveal,
                        child: const SizedBox(height: 20, width: 120),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An episode's picture, blurred while it's not seen yet.
///
/// A real blur, soft as a lens out of focus, but worked out once per
/// picture, off the frame (see BakedBackdrop): after that a scroll through
/// a season only copies it. (A blur filter per episode cost every frame;
/// the picture drawn from a few pixels looked like big squares.) The sharp
/// one is only asked for once it's shown, fading in under the soft one.
class _VeiledStill extends StatelessWidget {
  const _VeiledStill({
    required this.veiled,
    required this.url,
    required this.child,
  });
  final bool veiled;
  final String url;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (!veiled) child,
      IgnorePointer(
        child: AnimatedOpacity(
          opacity: veiled ? 1 : 0,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppMotion.normal,
          curve: AppMotion.enter,
          child: veiled
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    const LoadingBlock(radius: 0),
                    BakedBackdrop(
                      url: url,
                      opacity: 1,
                      dim: 0.8,
                      blur: 9,
                      fadeFrom: 1,
                      decodeWidth: 300,
                    ),
                  ],
                )
              : const SizedBox.shrink(),
        ),
      ),
    ],
  );
}

/// An episode without a picture: the evening sky and a screen.
class _NoStill extends StatelessWidget {
  const _NoStill();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [SunnyColors.arrebol, SunnyColors.penumbra, SunnyColors.ocaso],
      ),
    ),
    child: Center(
      child: Icon(Icons.live_tv_rounded, color: Colors.white54, size: 28),
    ),
  );
}

class _ViewingsCard extends ConsumerWidget {
  const _ViewingsCard({required this.movie});
  final Movie movie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final actions = ref.read(movieActionsProvider);
    final canRemove = !(movie.status.isSeen && movie.viewings.length <= 1);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.movieViewings.toUpperCase(),
                      style: AppFonts.label(),
                    ),
                    const SizedBox(height: 2),
                    RollingText(
                      l.movieViewingsCount(movie.viewings.length),
                      value: movie.viewings.length,
                      style: AppFonts.ui(
                        size: AppFontSize.title,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              SunButton(
                label: movie.viewings.isEmpty
                    ? l.movieMarkSeen
                    : l.movieSeenAgain,
                color: CoverTone.of(context, SunnyColors.sol),
                icon: Icons.replay_rounded,
                // A viewing is marked the day it happens: today, never a
                // day gone (a streak can't be mended after the fact).
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  actions.seenAgain(movie);
                },
              ),
            ],
          ),
          // To see it once more: a mark, until it's seen again.
          if (movie.status.isSeen)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: GlassChip(
                  label: l.movieWantAgain,
                  icon: movie.again
                      ? Icons.check_rounded
                      : Icons.event_repeat_rounded,
                  selected: movie.again,
                  color: CoverTone.of(context, SunnyColors.sol),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    actions.wantAgain(movie, !movie.again);
                  },
                ),
              ),
            ),
          // Each day seen: the list grows and shrinks by them, not at once.
          AnimatedSize(
            duration: AppMotion.normal,
            curve: AppMotion.move,
            alignment: Alignment.topCenter,
            child: movie.viewings.isEmpty
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Column(
                      children: [
                        // Keyed by their place from the first: one day can
                        // have two.
                        for (final (i, at)
                            in movie.viewings.indexed.toList().reversed)
                          _Viewing(
                            key: ValueKey(i),
                            at: at,
                            note: movie.noteOf(at),
                            onNote: () => _editViewing(context, ref, movie, at),
                            onRemove: canRemove
                                ? () {
                                    actions.removeViewing(movie, at);
                                    showSunnySnack(
                                      context,
                                      l.movieViewingRemoved,
                                      icon: Icons.close_rounded,
                                      action: l.movieUndo,
                                      onAction: () => actions.putViewingBack(
                                        movie,
                                        at,
                                        movie.noteOf(at),
                                      ),
                                    );
                                  }
                                : null,
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// One time it was seen: the day, and what was said of it (a tap writes
/// it).
class _Viewing extends StatelessWidget {
  const _Viewing({
    super.key,
    required this.at,
    required this.note,
    required this.onNote,
    required this.onRemove,
  });
  final DateTime at;
  final String? note;
  final VoidCallback onNote;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Semantics(
            button: true,
            child: Pressable(
              radius: AppRadius.chip,
              onTap: onNote,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Icon(
                        Icons.wb_sunny_rounded,
                        size: 14,
                        color: SunnyColors.sol,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatDay(at),
                            style: AppFonts.ui(color: AppColors.lunaDim),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            note ?? l.movieViewingNoteAdd,
                            style: note == null
                                ? AppFonts.ui(
                                    size: AppFontSize.caption,
                                    color: AppColors.lunaFaint,
                                  )
                                : AppFonts.ui(height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (onRemove case final remove?)
          IconButton(
            tooltip: l.movieRemoveViewing,
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.close_rounded,
              size: 16,
              color: AppColors.lunaFaint,
            ),
            onPressed: remove,
          ),
      ],
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  const _ReviewCard({required this.movie});
  final Movie movie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final review = movie.review;
    return GlassCard(
      onTap: () => _editReview(context, ref, movie),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.movieReview.toUpperCase(),
                  style: AppFonts.label(),
                ),
              ),
              if (review != null)
                const Icon(
                  Icons.edit_rounded,
                  size: 16,
                  color: AppColors.lunaFaint,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Written, changed or cleared: the new words fade in over the
          // old as the card takes their height.
          AnimatedSize(
            duration: AppMotion.normal,
            curve: AppMotion.move,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: AppMotion.normal,
              layoutBuilder: (current, previous) => Stack(
                fit: StackFit.passthrough,
                alignment: Alignment.topLeft,
                children: [...previous, ?current],
              ),
              child: review == null
                  ? WriteReview(
                      key: const ValueKey(null),
                      label: l.movieWriteReview,
                      color: CoverTone.of(context, SunnyColors.sol),
                    )
                  : Text(
                      review,
                      key: ValueKey(review),
                      style: AppFonts.ui(
                        size: AppFontSize.bodyLg,
                        color: AppColors.luna,
                        height: 1.45,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _editReview(BuildContext context, WidgetRef ref, Movie movie) {
  final actions = ref.read(movieActionsProvider);
  return showGlassSheet(
    context,
    builder: (_) => SingleChildScrollView(
      child: _WordsSheet(
        title: movie.title,
        text: movie.review,
        hint: context.l.movieReviewHint,
        onSave: (text) => actions.review(movie, text),
      ),
    ),
  );
}

/// What's said of the viewing on [at].
Future<void> _editViewing(
  BuildContext context,
  WidgetRef ref,
  Movie movie,
  DateTime at,
) {
  final actions = ref.read(movieActionsProvider);
  return showGlassSheet(
    context,
    builder: (_) => SingleChildScrollView(
      child: _WordsSheet(
        title: movie.title,
        detail: formatDay(at),
        text: movie.noteOf(at),
        hint: context.l.movieViewingNoteHint,
        maxLength: Movie.maxViewingNote,
        onSave: (text) => actions.noteViewing(movie, at, text),
      ),
    ),
  );
}

/// A few words on a title: its review, or how one viewing went.
class _WordsSheet extends StatefulWidget {
  const _WordsSheet({
    required this.title,
    required this.text,
    required this.hint,
    required this.onSave,
    this.detail,
    this.maxLength,
  });
  final String title, hint;
  final String? text, detail;
  final int? maxLength;
  final Future<void> Function(String text) onSave;

  @override
  State<_WordsSheet> createState() => _WordsSheetState();
}

class _WordsSheetState extends State<_WordsSheet> {
  late final _text = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          if (widget.detail case final detail?)
            Text(detail, style: AppFonts.ui(color: AppColors.lunaDim)),
          const SizedBox(height: AppSpacing.md),
          GlassTextField(
            controller: _text,
            hint: widget.hint,
            autofocus: true,
            maxLines: 6,
            maxLength: widget.maxLength,
            keyboardType: TextInputType.multiline,
          ),
          const SizedBox(height: AppSpacing.lg),
          SunButton(
            label: l.movieSave,
            icon: Icons.check_rounded,
            onPressed: () async {
              await widget.onSave(_text.text);
              if (context.mounted) popIfShown(context);
            },
          ),
        ],
      ),
    );
  }
}

class _Cast extends StatelessWidget {
  const _Cast({required this.cast});
  final List<CastMember> cast;

  // Portraits like posters: as tall as the titles' rows, name under.
  static const width = 96.0;
  static const height = width * 3 / 2 + 52;

  @override
  Widget build(BuildContext context) {
    // The items alone don't learn of a new language: read it here.
    final l = context.l;
    return Bleed(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        // The next screenful built ahead: its covers are on their way before
        // the row is swiped to them, sharp as they come into sight.
        scrollCacheExtent: const ScrollCacheExtent.viewport(1),
        padding: Bleed.padding,
        itemCount: cast.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, i) {
          final c = cast[i];
          final id = c.id;
          // A tap: their other movies and series.
          final tile = SizedBox(
            width: width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Hero(
                  tag: 'persona-${id ?? c.name}',
                  child: MoviePoster(
                    url: MovieResult.image(c.photo, 'w185'),
                    title: c.name,
                    named: false,
                    width: width,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    weight: FontWeight.w600,
                  ),
                ),
                if (c.character != null)
                  Text(
                    c.character!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.micro,
                      color: AppColors.lunaFaint,
                    ),
                  ),
              ],
            ),
          );
          if (id == null) return tile;
          return Semantics(
            button: true,
            hint: l.personOpenHint,
            child: Pressable(
              radius: AppRadius.chip,
              onTap: () => context.push(
                '/persona/$id',
                extra: PersonResult(id: id, name: c.name, photo: c.photo),
              ),
              child: tile,
            ),
          );
        },
      ),
    );
  }
}

class _Recommended extends ConsumerWidget {
  const _Recommended({required this.title, required this.onExplore});
  final TitleRef title;

  /// Into the Madriguera from it.
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Its loading shape, then the titles fading in over it as the row
    // takes their height (or folding away if there are none).
    return AnimatedSize(
      duration: AppMotion.normal,
      curve: AppMotion.move,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: AppMotion.normal,
        layoutBuilder: (current, previous) => Stack(
          // Each as wide as it'd be alone (not shrunk to its words).
          fit: StackFit.passthrough,
          alignment: Alignment.topCenter,
          children: [...previous, ?current],
        ),
        child: _row(context, ref),
      ),
    );
  }

  Widget _row(BuildContext context, WidgetRef ref) {
    final async = ref.watch(movieSimilarProvider(title));
    final list = async.value;
    if (list == null && async.isLoading) {
      return const Padding(
        key: ValueKey(#loading),
        padding: EdgeInsets.only(top: AppSpacing.xl),
        child: CoverRowSkeleton(tileWidth: 96),
      );
    }
    if (list == null || list.isEmpty) {
      return const SizedBox(key: ValueKey(#none), width: double.infinity);
    }
    // The ones already in your cine wear their status, as in the grids.
    final owned = ref.watch(ownedMovieProvider);
    return Padding(
      key: const ValueKey(#list),
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(
            context.l.movieRecommended,
            trailing: Toned(
              SunnyColors.sol,
              builder: (context, tone) => TextButton.icon(
                onPressed: onExplore,
                icon: const Icon(Icons.hub_rounded, size: 18),
                label: Text(context.l.similarExplore),
                style: TextButton.styleFrom(foregroundColor: tone),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Bleed(
            height: 190,
            // Its posters are the library's too: they fly only to and from
            // the ficha opened here, not as this one comes or goes.
            child: SettledFlights(
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                // The next screenful built ahead: its covers are on their way before
                // the row is swiped to them, sharp as they come into sight.
                scrollCacheExtent: const ScrollCacheExtent.viewport(1),
                padding: Bleed.padding,
                itemCount: list.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.md),
                itemBuilder: (context, i) {
                  final r = list[i];
                  final mine = owned(r);
                  final id = mine?.id ?? Movie.idFor(r.id, series: r.isSeries);
                  // What TMDB already said of it goes along: its ficha is
                  // drawn whole at once, its poster flying there and back,
                  // not a loading page first.
                  return Pressable(
                    radius: AppRadius.chip,
                    onTap: () => context.push(
                      '/pelicula/${Uri.encodeComponent(id)}',
                      extra: r,
                    ),
                    child: SizedBox(
                      width: 96,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              Hero(
                                tag: 'poster:$id',
                                flightShuttleBuilder: flyFromBelow,
                                child: MoviePoster(
                                  url: MovieResult.image(r.poster, 'w185'),
                                  title: r.title,
                                  named: false,
                                  width: 96,
                                ),
                              ),
                              if (mine != null)
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: MovieStatusDot(status: mine.status),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            children: [
                              KindMark(series: r.isSeries),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  r.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppFonts.ui(
                                    size: AppFontSize.caption,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
