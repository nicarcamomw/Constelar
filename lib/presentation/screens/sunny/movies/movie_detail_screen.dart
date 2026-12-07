import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/movie_providers.dart';
import '../../../widgets/baked_backdrop.dart';
import '../../../widgets/glass/glass.dart';
import '../../../widgets/glass/glass_controls.dart';
import '../../../widgets/loading_block.dart';
import '../../../widgets/media_carousel.dart';
import 'movie_grid.dart' show MakersLine;
import 'movie_visuals.dart';

/// One movie of the Controller's cinema, up close: status, rating,
/// viewings, review, and what TMDB knows about it.
class MovieDetailScreen extends ConsumerStatefulWidget {
  const MovieDetailScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends ConsumerState<MovieDetailScreen> {
  var _filled = false;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(movieProvider(widget.id));
    final movie = async.value;
    // Not in the cinema (opened from a related title): TMDB's own page.
    final title =
        movie?.ref ?? (async.hasValue ? movieRefFromId(widget.id) : null);
    final fetched = title == null
        ? null
        : ref.watch(movieDetailsProvider(title));
    final details = fetched?.value;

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
            MovieBackdrop(url: movie?.backdropUrl ?? details?.backdropUrl),
            _Body(movie: movie, details: details),
          ] else if (!async.hasValue ||
              (title != null && fetched?.hasError != true))
            const _Skeleton()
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

/// The page's shape while it comes: poster, title lines, chips, text.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        top + 150,
        AppSpacing.page,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              LoadingBlock(width: 118, height: 177, radius: 12),
              SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LoadingBlock(height: 24),
                    SizedBox(height: AppSpacing.sm),
                    FractionallySizedBox(
                      widthFactor: 0.6,
                      child: LoadingBlock(height: 14),
                    ),
                    SizedBox(height: AppSpacing.sm),
                    FractionallySizedBox(
                      widthFactor: 0.8,
                      child: LoadingBlock(height: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const Wrap(
            spacing: AppSpacing.sm,
            children: [
              LoadingBlock(width: 92, height: 36, radius: 18),
              LoadingBlock(width: 92, height: 36, radius: 18),
              LoadingBlock(width: 92, height: 36, radius: 18),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const LoadingBlock(height: 180, radius: AppRadius.card),
          const SizedBox(height: AppSpacing.xl),
          for (final w in const [1.0, 1.0, 0.7])
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: FractionallySizedBox(
                widthFactor: w,
                child: const LoadingBlock(height: 14),
              ),
            ),
        ],
      ),
    );
  }
}

/// The movie's own still, fading into the dusk behind everything.
class MovieBackdrop extends StatelessWidget {
  const MovieBackdrop({super.key, required this.url});
  final String? url;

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
            : BakedBackdrop(url: url!, opacity: 0.6, fadeFrom: 0.35),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.movie, required this.details})
    : assert(movie != null || details != null);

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
        top + 150,
        AppSpacing.page,
        bottom + AppSpacing.xxl,
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Hero(
              tag: 'poster:$id',
              child: MoviePoster(
                url: MovieResult.image(poster, 'w342'),
                title: title,
                width: 118,
                glow: 0.35,
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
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
        // Trailers and stills, then what it's about: in the app's language.
        if (d != null && (d.videos.isNotEmpty || d.images.isNotEmpty)) ...[
          const SizedBox(height: AppSpacing.xl),
          MediaCarousel(
            accent: SunnyColors.sol,
            videos: d.videos,
            images: [
              for (final p in d.images)
                (
                  thumb: MovieResult.image(p, 'w780')!,
                  full: MovieResult.image(p, 'w1280')!,
                ),
            ],
          ).animate().fadeIn(duration: AppMotion.slow),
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
            SummaryText(d!.summary!, accent: SunnyColors.sol),
        ],
        if (m != null) ...[
          const SizedBox(height: AppSpacing.lg),
          _RatingCard(movie: m),
          const SizedBox(height: AppSpacing.md),
          if (m.isSeries) _EpisodesCard(movie: m) else _ViewingsCard(movie: m),
          const SizedBox(height: AppSpacing.md),
          _ReviewCard(movie: m),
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
          _Cast(cast: d.cast),
        ],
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
  final messenger = ScaffoldMessenger.of(context);
  Navigator.pop(context);
  // The page is gone: the snack goes to the screen underneath.
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      persist: false,
      duration: const Duration(seconds: 5),
      margin: EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        MediaQuery.paddingOf(context).bottom + 92,
      ),
      backgroundColor: SunnyColors.penumbra.withValues(alpha: 0.95),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card - 4),
        side: BorderSide(color: SunnyColors.sol.withValues(alpha: 0.35)),
      ),
      content: Text(
        l.movieDeleted(movie.title),
        style: AppFonts.ui(size: AppFontSize.bodyLg),
      ),
      action: SnackBarAction(
        label: l.movieUndo,
        textColor: SunnyColors.sol,
        onPressed: () => actions.restore(movie),
      ),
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
          GestureDetector(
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
    final rating = movie.rating ?? 0;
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
          for (var i = 1; i <= 5; i++)
            Semantics(
              button: true,
              selected: i <= rating,
              label: '$i/5',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref
                      .read(movieActionsProvider)
                      .rate(movie, movie.rating == i ? null : i);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: AnimatedScale(
                    scale: i <= rating ? 1.08 : 1,
                    duration: AppMotion.fast,
                    child: Icon(
                      i <= rating
                          ? Icons.wb_sunny_rounded
                          : Icons.wb_sunny_outlined,
                      size: 26,
                      color: i <= rating
                          ? SunnyColors.sol
                          : AppColors.lunaFaint,
                    ),
                  ),
                ),
              ),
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
                    GestureDetector(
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
                onPressed: () async {
                  HapticFeedback.mediumImpact();
                  final now = DateTime.now();
                  final day = await showDatePicker(
                    context: context,
                    initialDate: now,
                    firstDate: DateTime(1900),
                    lastDate: now,
                  );
                  if (day == null) return;
                  // Today keeps the time; another day sits at noon.
                  final at = DateUtils.isSameDay(day, now)
                      ? now
                      : DateTime(day.year, day.month, day.day, 12);
                  await actions.seenAgain(movie, at);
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

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cast.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, i) {
          final c = cast[i];
          final photo = MovieResult.image(c.photo, 'w185');
          final id = c.id;
          // A tap: their other movies and series.
          final tile = SizedBox(
            width: 76,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: SunnyColors.arrebol,
                  backgroundImage: photo == null
                      ? null
                      : CachedNetworkImageProvider(photo, maxWidth: 160),
                  child: photo == null
                      ? Text(
                          movieInitials(c.name),
                          style: AppFonts.ui(weight: FontWeight.w600),
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  c.name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    weight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                if (c.character != null)
                  Text(
                    c.character!,
                    maxLines: 1,
                    textAlign: TextAlign.center,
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
            hint: context.l.personOpenHint,
            child: GestureDetector(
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
    final list = ref.watch(movieSimilarProvider(title)).value;
    if (list == null || list.isEmpty) return const SizedBox.shrink();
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
                return GestureDetector(
                  onTap: () => context.push(
                    '/pelicula/${Uri.encodeComponent(Movie.idFor(r.id, series: r.isSeries))}',
                  ),
                  child: SizedBox(
                    width: 96,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MoviePoster(
                          url: MovieResult.image(r.poster, 'w185'),
                          title: r.title,
                          width: 96,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          r.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            weight: FontWeight.w600,
                          ),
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
