import 'dart:ui' show ImageFilter, TileMode;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../domain/logic/spoilers.dart';
import '../../../state/spoiler_providers.dart';
import '../../../widgets/spoiler_veil.dart';
import '../../../widgets/glow.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/movie_providers.dart';
import '../../../widgets/baked_backdrop.dart';
import '../../../widgets/glass/glass.dart';
import '../../../widgets/glass/glass_controls.dart';
import '../../../widgets/glass/top_notice.dart';
import '../../../widgets/glide_rating.dart';
import '../../../widgets/loading_block.dart';
import '../../../widgets/media_carousel.dart';
import '../../../widgets/game/game_visuals.dart' show HeroArt, WholeImage;
import 'movie_grid.dart' show MakersLine;
import 'movie_visuals.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/hero_flight.dart';
import '../../../widgets/arrive.dart';
import '../../bridge/bridge_cards.dart';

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

  /// The poster lifted away (its eye): the backdrop behind shows whole.
  final _peek = ValueNotifier(false);

  @override
  void dispose() {
    _peek.dispose();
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
    final details =
        fetched?.value ?? (movie == null && ready ? widget.initial : null);

    // A movie added from a list learns its runtime and director here.
    if (!_filled &&
        movie != null &&
        details != null &&
        movie.enrichedWith(details, DateTime.now()) != null) {
      _filled = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.read(movieActionsProvider).fillIn(movie, details),
      );
    }

    return Scaffold(
      backgroundColor: SunnyColors.ocaso,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (movie != null || details != null) ...[
            MovieBackdrop(
              url: movie?.backdropUrl ?? details?.backdropUrl,
              lit: _peek,
            ),
            _Body(
              movie: movie,
              details: details,
              peek: _peek,
              loading: fetched?.value == null && fetched?.isLoading == true,
            ),
          ] else if (!ready || (title != null && fetched?.hasError != true))
            const DetailSkeleton()
          else
            Center(
              child: Text(
                context.l.movieGone,
                style: AppFonts.ui(color: AppColors.lunaDim),
              ),
            ),
          const TopScrim(color: SunnyColors.ocaso),
          Positioned(
            top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
            left: AppSpacing.page,
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: context.l.back,
              onTap: () => Navigator.maybePop(context),
            ),
          ),
        ],
      ),
    );
  }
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
  const MovieBackdrop({super.key, required this.url, this.lit});
  final String? url;

  /// While true the still comes up whole and bright (the poster in front
  /// of it is away).
  final ValueListenable<bool>? lit;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 340,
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
            : lit == null
            ? BakedBackdrop(url: url!, opacity: 0.6, fadeFrom: 0.35)
            : Stack(
                fit: StackFit.expand,
                children: [
                  BakedBackdrop(url: url!, opacity: 0.6, fadeFrom: 0.35),
                  _LitBackdrop(url: url!, lit: lit!),
                ],
              ),
      ),
    );
  }
}

/// The same still at full strength, over the dim one, while [lit]. Baked
/// the first time it's wanted.
class _LitBackdrop extends StatefulWidget {
  const _LitBackdrop({required this.url, required this.lit});
  final String url;
  final ValueListenable<bool> lit;

  @override
  State<_LitBackdrop> createState() => _LitBackdropState();
}

class _LitBackdropState extends State<_LitBackdrop> {
  var _wanted = false;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: widget.lit,
    builder: (context, on, _) {
      _wanted |= on;
      if (!_wanted) return const SizedBox.shrink();
      return AnimatedOpacity(
        opacity: on ? 1 : 0,
        duration: AppMotion.normal,
        curve: AppMotion.enter,
        child: BakedBackdrop(url: widget.url, opacity: 1, fadeFrom: 0.7),
      );
    },
  );
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.movie,
    required this.details,
    required this.peek,
    this.loading = false,
  }) : assert(movie != null || details != null);

  /// Whether the poster is lifted away, for the backdrop behind.
  final ValueNotifier<bool> peek;

  /// TMDB's part is still on its way: its shape stands in for it.
  final bool loading;

  /// Null for a title not in the cinema yet: shown from TMDB, with a way
  /// to keep it.
  final Movie? movie;
  final MovieResult? details;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final actions = ref.read(movieActionsProvider);
    final m = movie;
    final d = details;
    final series = m?.isSeries ?? d!.isSeries;
    final id = m?.id ?? Movie.idFor(d!.id, series: series);
    final title = m?.title ?? d!.title;
    final originalTitle = m == null ? d?.originalTitle : m.originalTitle;
    final year = m?.year ?? d?.year;
    final poster = m?.poster ?? d?.poster;
    final genres = m != null && m.genres.isNotEmpty
        ? m.genres
        : (d?.genres ?? const <String>[]);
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

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        // Just under the back button, as a game's ficha; the poster and
        // the title start on one line.
        top + 72,
        AppSpacing.page,
        bottom + AppSpacing.xxl,
      ),
      children: [
        // The poster whole and large, at its own shape; the title under it.
        Center(
          child: _PeekPoster(
            canPeek: (m?.backdrop ?? d?.backdrop) != null,
            peek: peek,
            child: Hero(
              tag: 'poster:$id',
              flightShuttleBuilder: flyFromBelow,
              child: HeroArt(
                url: MovieResult.image(poster, 'w780'),
                thumb: MovieResult.image(poster),
                width: HeroArt.widthFor(context),
                aspect: 2 / 3,
                glow: SunnyColors.sol.withValues(alpha: 0.35),
                fallback: MoviePoster(
                  url: null,
                  title: title,
                  width: HeroArt.widthFor(context),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppFonts.display(size: AppFontSize.headline),
                  ),
                  if (originalTitle != null && originalTitle != title)
                    Text(
                      originalTitle,
                      style: AppFonts.ui(color: AppColors.lunaFaint),
                    ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(meta, style: AppFonts.ui(color: AppColors.lunaDim)),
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
                        child: Row(
                          children: [
                            const Icon(
                              Icons.event_rounded,
                              size: 15,
                              color: SunnyColors.sol,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                l.estrenoNextEpisode(formatDay(next)),
                                style: AppFonts.ui(color: SunnyColors.sol),
                              ),
                            ),
                          ],
                        ),
                      ),
                  const SizedBox(height: AppSpacing.sm),
                  if (d?.imdbRating != null || imdbUrl != null)
                    _ImdbLine(
                      rating: d?.imdbRating,
                      votes: d?.imdbVotes,
                      url: imdbUrl,
                    ),
                ],
              ),
            ),
          ],
        ),
        if (genres.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            genres.map((g) => movieGenreName(l, g)).join(' · '),
            style: AppFonts.label(color: SunnyColors.sol),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final s
                in series ? MovieStatus.forSeries : MovieStatus.forMovies)
              // Dropping is only for a title already kept.
              if (m != null || s != MovieStatus.abandonada)
                GlassChip(
                  label: m == null && s == MovieStatus.vista && !series
                      ? l.movieMarkSeen
                      : s.label(l, series: series),
                  icon: s.icon,
                  color: s.color,
                  selected: m?.status == s,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    if (m != null) {
                      actions.setStatus(m, s);
                    } else {
                      // Kept: this same page turns into its full ficha.
                      actions.add(d!, s);
                      showSunnySnack(context, l.movieStoring, detail: title);
                    }
                  },
                ),
          ],
        ),
        if (loading) ...[
          const SizedBox(height: AppSpacing.xl),
          // The summary already shows (from the search): only the trailers'.
          if (d?.summary != null)
            const LoadingBlock(height: 180, radius: 16)
          else
            const SummarySkeleton(),
        ],
        // Trailers and stills, then what it's about: in the app's language.
        if (d != null && (d.videos.isNotEmpty || d.images.isNotEmpty)) ...[
          const SizedBox(height: AppSpacing.xl),
          // Its pictures wait for the page to finish opening; each fades
          // in on its own as it comes.
          AfterArrival(
            placeholder: const MediaCarouselSkeleton(),
            child: MediaCarousel(
              accent: SunnyColors.sol,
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
        ],
        if (d?.tagline != null || d?.summary != null) ...[
          const SizedBox(height: AppSpacing.xl),
          SectionLabel(l.summaryTitle),
          if (d?.tagline != null)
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
          if (d?.summary != null)
            SummaryText(
              d!.summary!,
              accent: SunnyColors.sol,
              // Seen already: nothing left to spoil.
              veil:
                  ref.watch(spoilerGuardProvider) &&
                      m?.status != MovieStatus.vista &&
                      Spoilers.summaryTells(d.summary)
                  ? l.spoilerEnding
                  : null,
            ),
        ],
        if (m != null) ...[
          const SizedBox(height: AppSpacing.lg),
          _RatingCard(movie: m),
          const SizedBox(height: AppSpacing.md),
          if (m.isSeries) _EpisodesCard(movie: m) else _ViewingsCard(movie: m),
          const SizedBox(height: AppSpacing.md),
          _ReviewCard(movie: m),
          // Seen: the world it was born in, right away.
          if (m.ref case final t? when m.status == MovieStatus.vista)
            OriginalsCard(
              title: t,
              seen: true,
              margin: const EdgeInsets.only(top: AppSpacing.md),
            ),
        ],
        if (series && (d?.seasonList.isNotEmpty ?? false)) ...[
          const SizedBox(height: AppSpacing.xl),
          _Seasons(series: d!, seasons: d.seasonList, movie: m),
        ],
        if (d?.watch case final watch? when !watch.isEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          SectionLabel(l.movieWhereToWatch),
          const SizedBox(height: AppSpacing.xs),
          WatchSection(watch: watch),
        ],
        if (d != null && d.cast.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          SectionLabel(l.movieCast),
          const SizedBox(height: AppSpacing.sm),
          AfterArrival(
            placeholder: const SizedBox(height: _Cast.height),
            child: _Cast(cast: d.cast),
          ),
        ],
        if (m?.ref ?? d?.ref case final t? when m?.status != MovieStatus.vista)
          OriginalsCard(
            title: t,
            margin: const EdgeInsets.only(top: AppSpacing.xl),
          ),
        if (m?.ref ?? d?.ref case final t?) _Recommended(title: t),
        const SizedBox(height: AppSpacing.xxl),
        if (m != null)
          Center(
            child: TextButton.icon(
              onPressed: () => _delete(context, ref, m),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: Text(l.movieDelete),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFFF8A9A),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l.movieCredits,
          textAlign: TextAlign.center,
          style: AppFonts.ui(
            size: AppFontSize.micro,
            color: AppColors.lunaFaint,
          ),
        ),
      ],
    );
  }
}

Future<void> _delete(BuildContext context, WidgetRef ref, Movie movie) async {
  final l = context.l;
  final ok = await showGlassConfirm(
    context,
    title: l.movieDelete,
    message: movie.title,
    confirm: l.remove,
    confirmColor: const Color(0xFFFF8A9A),
  );
  if (!ok || !context.mounted) return;
  final actions = ref.read(movieActionsProvider);
  await actions.delete(movie);
  if (!context.mounted) return;
  // Kept before the page goes: the notice shows over the screen beneath.
  final overlay = Overlay.of(context, rootOverlay: true);
  Navigator.pop(context);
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
            l.movieImdbVotes(formatVotes(votes!)),
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaFaint,
            ),
          ),
        if (url != null)
          Pressable(
            radius: 8,
            onTap: () => launchUrl(
              Uri.parse(url!),
              mode: LaunchMode.externalApplication,
            ),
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

class _RatingCard extends ConsumerWidget {
  const _RatingCard({required this.movie});
  final Movie movie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.2,
      child: Row(
        children: [
          Expanded(
            child: Text(
              l.movieYourRating.toUpperCase(),
              style: AppFonts.label(),
            ),
          ),
          GlideRating(
            value: movie.rating,
            onChanged: (r) => ref.read(movieActionsProvider).rate(movie, r),
            lit: Icons.wb_sunny_rounded,
            off: Icons.wb_sunny_outlined,
            color: SunnyColors.sol,
            label: (i) => '$i/5',
            spin: 0.125,
          ),
        ],
      ),
    );
  }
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
      tint: SunnyColors.sol,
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
                      child: Text(
                        total == null
                            ? l.movieEpisodesSeenOpen(seen)
                            : l.movieEpisodesSeen(seen, total),
                        style: AppFonts.ui(
                          size: AppFontSize.title,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (seen > 0)
                IconButton(
                  tooltip: l.movieEpisodeBack,
                  onPressed: () => actions.setEpisodes(movie, seen - 1),
                  icon: const Icon(
                    Icons.remove_rounded,
                    color: AppColors.lunaFaint,
                  ),
                ),
              SunButton(
                label: l.movieEpisodeNext,
                icon: Icons.add_rounded,
                onPressed: done
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        actions.setEpisodes(movie, seen + 1);
                      },
              ),
            ],
          ),
          if (movie.seriesProgress case final p?) ...[
            const SizedBox(height: AppSpacing.md),
            GlowProgress(value: p, color: SunnyColors.sol, height: 5),
          ],
        ],
      ),
    );
  }

  Future<void> _pick(BuildContext context, MovieActions actions) async {
    final l = context.l;
    final field = TextEditingController(text: '${movie.episodesSeen}');
    final n = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SunnyColors.penumbra,
        title: Text(
          l.movieEpisodesSet,
          style: AppFonts.ui(weight: FontWeight.w600),
        ),
        content: TextField(
          controller: field,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            suffixText: movie.episodes == null ? null : '/ ${movie.episodes}',
          ),
          onSubmitted: (v) => Navigator.pop(context, int.tryParse(v)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, int.tryParse(field.text)),
            child: Text(l.save, style: const TextStyle(color: SunnyColors.sol)),
          ),
        ],
      ),
    );
    field.dispose();
    if (n != null) await actions.setEpisodes(movie, n);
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
    if (mounted) showGlassSnack(context, context.l.seriesKeptWatching);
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
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: widget.seasons.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, i) {
              final s = widget.seasons[i];
              // A season seen whole wears a check.
              final whole = m != null && seen >= _before(s) + s.episodes;
              return GlassChip(
                label: l.seasonShort(s.number),
                icon: whole ? Icons.check_rounded : null,
                color: SunnyColors.sol,
                selected: s.number == season.number,
                onTap: () => setState(() => _picked = s.number),
              );
            },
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
          child: switch (async) {
            AsyncData(:final value) when value.isNotEmpty => Column(
              children: [
                for (final e in value)
                  _EpisodeRow(
                    key: ValueKey('${season.number}-${e.number}'),
                    episode: e,
                    seen: offset + e.number <= seen,
                    veiled:
                        guard &&
                        Spoilers.episodeHidden(
                          at: offset + e.number,
                          seen: seen,
                        ),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      final at = offset + e.number;
                      _mark(at <= seen ? at - 1 : at);
                    },
                  ),
              ],
            ),
            AsyncError() || AsyncData() => ListTile(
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
            ),
            _ => const Padding(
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
            ),
          },
        ),
      ],
    );
  }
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
                ? SunnyColors.sol.withValues(alpha: 0.18)
                : Colors.transparent,
            border: Border.all(
              color: SunnyColors.sol.withValues(alpha: whole ? 0.7 : 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                whole ? Icons.check_circle_rounded : Icons.done_all_rounded,
                size: 16,
                color: SunnyColors.sol,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                whole ? l.seasonSeenWhole : l.seasonMarkWhole,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  weight: FontWeight.w600,
                  color: SunnyColors.sol,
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
                      if (done)
                        ColoredBox(
                          color: SunnyColors.ocaso.withValues(alpha: 0.45),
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
                              color: done ? SunnyColors.sol : Colors.white70,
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
                    Text(
                      titleTells
                          ? l.episodeFallback(e.number)
                          : e.name ?? l.episodeFallback(e.number),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        weight: FontWeight.w600,
                        color: done ? AppColors.lunaDim : AppColors.luna,
                      ),
                    ),
                    if (caption.isNotEmpty)
                      Text(
                        caption,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: done ? SunnyColors.sol : AppColors.lunaFaint,
                        ),
                      ),
                    if (overview.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      SpoilerVeil(
                        veiled: widget.veiled,
                        label: l.spoilerNotSeen,
                        accent: SunnyColors.sol,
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
                        accent: SunnyColors.sol,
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
class _VeiledStill extends StatelessWidget {
  const _VeiledStill({required this.veiled, required this.child});
  final bool veiled;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: veiled ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.normal,
    curve: AppMotion.enter,
    child: child,
    builder: (context, k, child) => k == 0
        ? child!
        : ImageFiltered(
            imageFilter: ImageFilter.blur(
              sigmaX: 14 * k,
              sigmaY: 14 * k,
              tileMode: TileMode.clamp,
            ),
            child: child,
          ),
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
                    Text(
                      l.movieViewingsCount(movie.viewings.length),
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
          if (movie.viewings.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            for (final at in movie.viewings.reversed)
              Row(
                children: [
                  const Icon(
                    Icons.wb_sunny_rounded,
                    size: 14,
                    color: SunnyColors.sol,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      formatDay(at),
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  ),
                  if (canRemove)
                    IconButton(
                      tooltip: l.movieRemoveViewing,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.lunaFaint,
                      ),
                      onPressed: () => actions.removeViewing(movie, at),
                    ),
                ],
              ),
          ],
        ],
      ),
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
              const Icon(
                Icons.edit_rounded,
                size: 16,
                color: AppColors.lunaFaint,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            review ?? l.movieWriteReview,
            style: AppFonts.ui(
              size: AppFontSize.bodyLg,
              color: review == null ? SunnyColors.alba : AppColors.luna,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _editReview(BuildContext context, WidgetRef ref, Movie movie) =>
    showGlassSheet(context, builder: (_) => _ReviewSheet(movie: movie));

class _ReviewSheet extends ConsumerStatefulWidget {
  const _ReviewSheet({required this.movie});
  final Movie movie;

  @override
  ConsumerState<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<_ReviewSheet> {
  late final _text = TextEditingController(text: widget.movie.review);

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
            widget.movie.title,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassTextField(
            controller: _text,
            hint: l.movieReviewHint,
            autofocus: true,
            maxLines: 6,
            keyboardType: TextInputType.multiline,
          ),
          const SizedBox(height: AppSpacing.lg),
          SunButton(
            label: l.movieSave,
            icon: Icons.check_rounded,
            onPressed: () async {
              await ref
                  .read(movieActionsProvider)
                  .review(widget.movie, _text.text);
              if (context.mounted) Navigator.pop(context);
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
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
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
  const _Recommended({required this.title});
  final TitleRef title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(movieSimilarProvider(title));
    final list = async.value;
    if (list == null && async.isLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: AppSpacing.xl),
        child: CoverRowSkeleton(tileWidth: 96),
      );
    }
    if (list == null || list.isEmpty) return const SizedBox.shrink();
    // The ones already in your cine wear their status, as in the grids.
    final owned = ref.watch(ownedMovieProvider);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(context.l.movieRecommended),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 190,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, i) {
                final r = list[i];
                final mine = owned(r);
                return Pressable(
                  radius: AppRadius.chip,
                  onTap: () => context.push(
                    '/pelicula/${Uri.encodeComponent(mine?.id ?? Movie.idFor(r.id, series: r.isSeries))}',
                  ),
                  child: SizedBox(
                    width: 96,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            MoviePoster(
                              url: MovieResult.image(r.poster, 'w185'),
                              title: r.title,
                              width: 96,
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
        ],
      ),
    );
  }
}

/// The ficha's poster. One tap on it shows a small eye in its corner; the
/// eye lifts the poster away, so only the ficha's own backdrop behind it
/// shows (bright, see [MovieBackdrop.lit]); the eye again (or a tap
/// there) brings the poster back.
class _PeekPoster extends StatefulWidget {
  const _PeekPoster({
    required this.canPeek,
    required this.peek,
    required this.child,
  });

  /// There's a backdrop behind to see.
  final bool canPeek;

  /// Set while the poster is away.
  final ValueNotifier<bool> peek;
  final Widget child;

  @override
  State<_PeekPoster> createState() => _PeekPosterState();
}

class _PeekPosterState extends State<_PeekPoster> {
  var _eye = false;
  var _peeking = false;
  Timer? _fade;

  void _setPeeking(bool on) {
    _peeking = on;
    widget.peek.value = on;
  }

  /// The eye goes again by itself a while after it came, unless the
  /// poster is away (it's the way back then).
  void _fadeLater() {
    _fade?.cancel();
    if (!_eye || _peeking) return;
    _fade = Timer(const Duration(seconds: 4), () {
      if (mounted && !_peeking) setState(() => _eye = false);
    });
  }

  void _tapPoster() {
    setState(() {
      if (_peeking) {
        _setPeeking(false);
      } else {
        _eye = !_eye;
      }
    });
    _fadeLater();
  }

  void _tapEye() {
    HapticFeedback.selectionClick();
    setState(() {
      _setPeeking(!_peeking);
      _eye = true;
    });
    _fadeLater();
  }

  @override
  void dispose() {
    _fade?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.canPeek) return widget.child;
    final l = context.l;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _tapPoster,
          child: AnimatedOpacity(
            opacity: _peeking ? 0 : 1,
            duration: AppMotion.normal,
            curve: AppMotion.enter,
            child: widget.child,
          ),
        ),
        Positioned(
          top: AppSpacing.sm,
          right: AppSpacing.sm,
          child: IgnorePointer(
            ignoring: !_eye,
            child: AnimatedOpacity(
              opacity: _eye ? 1 : 0,
              duration: AppMotion.fast,
              child: Semantics(
                button: true,
                label: _peeking ? l.posterUnpeek : l.posterPeek,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _tapEye,
                  // A bigger target than it looks.
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x59000000),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(7),
                        child: Icon(
                          _peeking
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                          color: const Color(0xE6FFFFFF),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
