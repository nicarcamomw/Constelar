import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../data/remote/movie_search_service.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../navigation/app_shell.dart';
import '../../../state/movie_providers.dart';
import '../../../widgets/glass/glass_controls.dart';
import 'movie_quick_menu.dart';
import 'movie_sheets.dart';
import 'movie_visuals.dart';

/// Buscar in Sunny: any movie in TMDB, one tap from the library.
class MovieSearchScreen extends ConsumerStatefulWidget {
  const MovieSearchScreen({super.key});

  @override
  ConsumerState<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends ConsumerState<MovieSearchScreen> {
  late final TextEditingController _controller;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(movieSearchTextProvider),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    // Not the text itself: a letter typed rebuilds the screen only when
    // it changes what shows (results, the clear button).
    final searching = ref.watch(
      movieSearchTextProvider.select((t) => t.trim().length >= 2),
    );
    final empty = ref.watch(
      movieSearchTextProvider.select((t) => t.trim().isEmpty),
    );
    final kind = ref.watch(movieSearchKindProvider);
    final results = searching
        ? ref.watch(movieSearchResultsProvider)
        : ref.watch(movieTrendingProvider);
    // While a new search loads, the last results stay (dimmed) instead of
    // the grid blinking away on every letter.
    final loading = results.isLoading;
    final list = results.value
        ?.where((r) => kind == null || r.isSeries == kind)
        .toList();
    final recent = searching
        ? const <String>[]
        : ref.watch(movieRecentSearchesProvider).value ?? const <String>[];
    final top = MediaQuery.paddingOf(context).top;
    ref.listen(searchFocusProvider, (_, _) => _focus.requestFocus());

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            top + AppSpacing.lg,
            AppSpacing.page,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.navSearch,
                  style: AppFonts.display(size: AppFontSize.display),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l.movieSearchSubtitle,
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
                const SizedBox(height: AppSpacing.lg),
                GlassTextField(
                  controller: _controller,
                  focusNode: _focus,
                  hint: l.movieName,
                  icon: Icons.local_movies_rounded,
                  textInputAction: TextInputAction.search,
                  textCapitalization: TextCapitalization.none,
                  onChanged: ref.read(movieSearchTextProvider.notifier).set,
                  onSubmitted: (q) => rememberMovieSearch(ref, q),
                  suffix: empty
                      ? null
                      : IconButton(
                          tooltip: l.close,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.lunaFaint,
                          ),
                          onPressed: () {
                            _controller.clear();
                            ref.read(movieSearchTextProvider.notifier).set('');
                            // Cleared to type something else.
                            _focus.requestFocus();
                          },
                        ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final (k, label) in [
                      (null, l.movieKindAll),
                      (false, l.movieKindMovies),
                      (true, l.movieKindSeries),
                    ])
                      GlassChip(
                        label: label,
                        color: SunnyColors.alba,
                        selected: kind == k,
                        onTap: () =>
                            ref.read(movieSearchKindProvider.notifier).set(k),
                      ),
                  ],
                ),
                if (recent.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _RecentSearches(recent: recent, onPick: _pick),
                ],
                const SizedBox(height: AppSpacing.lg),
                SectionLabel(searching ? l.searchResults : l.movieTrending),
                // A thin line while the next results come, over the last.
                SizedBox(
                  height: 2,
                  child: AnimatedOpacity(
                    opacity: loading && list != null ? 1 : 0,
                    duration: AppMotion.fast,
                    child: const LinearProgressIndicator(
                      minHeight: 2,
                      color: SunnyColors.sol,
                      backgroundColor: Colors.transparent,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
        if (results.hasError && !loading)
          _message(
            context,
            _SearchError(error: results.error!, onRetry: _retry),
          )
        else if (list == null)
          _skeleton(context)
        else if (list.isEmpty && searching && !loading)
          _message(
            context,
            _NoMatch(query: ref.read(movieSearchTextProvider).trim()),
          )
        else
          SliverOpacity(
            opacity: loading ? 0.45 : 1,
            sliver: _grid(context, list),
          ),
      ],
    );
  }

  /// A recent search, picked: in the field and searched again.
  void _pick(String query) {
    _controller.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    ref.read(movieSearchTextProvider.notifier).set(query);
    FocusManager.instance.primaryFocus?.unfocus();
  }

  /// Posters still on their way: the grid's shape, breathing.
  Widget _skeleton(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      0,
      AppSpacing.page,
      navBarClearance(context),
    ),
    sliver: SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: AppSpacing.lg,
        crossAxisSpacing: AppSpacing.md,
        childAspectRatio: 0.52,
      ),
      itemCount: 9,
      itemBuilder: (context, i) =>
          Semantics(
                label: i == 0 ? context.l.movieSearchLoading : null,
                child: const _SkeletonTile(),
              )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .fade(
                begin: 0.35,
                end: 0.8,
                delay: (i % 3 * 120).ms,
                duration: 900.ms,
              ),
    ),
  );

  void _retry() {
    ref.invalidate(movieSearchResultsProvider);
    ref.invalidate(movieTrendingProvider);
  }

  Widget _message(BuildContext context, Widget child) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      AppSpacing.xxl,
      AppSpacing.page,
      navBarClearance(context),
    ),
    sliver: SliverToBoxAdapter(child: child),
  );

  Widget _grid(BuildContext context, List<MovieResult> movies) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        navBarClearance(context),
      ),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context);
          final tile = (constraints.crossAxisExtent - 2 * AppSpacing.md) / 3;
          final extent =
              tile * 3 / 2 +
              AppSpacing.sm +
              scale.scale(AppFontSize.body) * 1.2 * 2 +
              scale.scale(AppFontSize.caption) * 1.5 +
              4;
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: AppSpacing.lg,
              crossAxisSpacing: AppSpacing.md,
              mainAxisExtent: extent,
            ),
            itemCount: movies.length + 1,
            itemBuilder: (context, i) {
              if (i == movies.length) {
                return _ManualTile(
                  title: ref.read(movieSearchTextProvider).trim(),
                );
              }
              return MovieTile(
                    result: movies[i],
                    key: ValueKey('${movies[i].isSeries}:${movies[i].id}'),
                    onOpen: () => rememberMovieSearch(
                      ref,
                      ref.read(movieSearchTextProvider),
                    ),
                  )
                  .animate(delay: (i.clamp(0, 12) * 35).ms)
                  .fadeIn(duration: AppMotion.normal)
                  .scaleXY(
                    begin: 0.94,
                    curve: AppMotion.enter,
                    duration: AppMotion.normal,
                  );
            },
          );
        },
      ),
    );
  }
}

/// A poster in the grid: poster, title, year. A mark if already yours.
class MovieTile extends ConsumerWidget {
  const MovieTile({super.key, required this.result, this.onOpen});
  final MovieResult result;

  /// Called as its sheet opens (search keeps what led here).
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final owned = ref.watch(ownedMovieProvider)(result);
    final rating = result.rating;
    void open() {
      onOpen?.call();
      showMovieSheet(context, result);
    }

    // Held: where to keep it, right by the finger.
    void menu(Offset at) =>
        showMovieQuickMenu(context, result, at: at, onKept: onOpen);

    return Semantics(
      button: true,
      label: [
        result.title,
        if (result.isSeries) l.movieSeriesBadge,
        if (result.year != null) '${result.year}',
        if (rating != null && rating > 0) 'TMDB $rating%',
        if (owned != null) owned.status.label(l, series: result.isSeries),
      ].join(', '),
      hint: l.movieHoldToAdd,
      onLongPress: () {
        final box = context.findRenderObject() as RenderBox?;
        menu(
          box == null
              ? Offset.zero
              : box.localToGlobal(box.size.center(Offset.zero)),
        );
      },
      excludeSemantics: true,
      child: GestureDetector(
        onTap: open,
        onLongPressStart: (d) => menu(d.globalPosition),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: LayoutBuilder(
                builder: (context, c) => Stack(
                  children: [
                    MoviePoster(
                      url: MovieResult.image(
                        result.poster,
                        c.maxWidth > 110 ? 'w342' : 'w185',
                      ),
                      title: result.title,
                      width: c.maxWidth,
                    ),
                    if (result.isSeries)
                      const Positioned(top: 6, left: 6, child: SeriesBadge()),
                    if (owned != null)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: MovieStatusDot(status: owned.status),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              result.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.ui(
                size: AppFontSize.body,
                weight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            if (result.year != null || (rating != null && rating > 0))
              Text(
                [
                  if (result.year != null) '${result.year}',
                  // TMDB's score, as the sheet shows it.
                  if (rating != null && rating > 0) '$rating%',
                ].join(' · '),
                maxLines: 1,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaFaint,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ManualTile extends StatelessWidget {
  const _ManualTile({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l.movieNotHere,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () =>
            showAddMovieSheet(context, title: title.isEmpty ? null : title),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: SunnyColors.alba.withValues(alpha: 0.5),
                  ),
                  color: SunnyColors.alba.withValues(alpha: 0.06),
                ),
                child: const Center(
                  child: Icon(Icons.edit_rounded, color: SunnyColors.alba),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.l.movieNotHere,
              maxLines: 2,
              style: AppFonts.ui(
                size: AppFontSize.body,
                color: SunnyColors.alba,
                weight: FontWeight.w500,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A poster's place while results come.
class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    final box = BoxDecoration(
      color: SunnyColors.alba.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The poster takes what the cell leaves after the two lines.
        Expanded(child: DecoratedBox(decoration: box)),
        const SizedBox(height: AppSpacing.sm),
        FractionallySizedBox(
          widthFactor: 0.8,
          child: Container(height: 10, decoration: box),
        ),
        const SizedBox(height: 6),
        FractionallySizedBox(
          widthFactor: 0.4,
          child: Container(height: 8, decoration: box),
        ),
      ],
    );
  }
}

/// The last searches that led somewhere: one tap searches again.
class _RecentSearches extends ConsumerWidget {
  const _RecentSearches({required this.recent, required this.onPick});

  final List<String> recent;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(
          l.movieRecentSearches,
          trailing: TextButton(
            onPressed: () => forgetMovieSearches(ref),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: AppColors.lunaFaint,
            ),
            child: Text(l.movieRecentClear),
          ),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final q in recent)
              GlassChip(
                label: q,
                icon: Icons.history_rounded,
                color: SunnyColors.alba,
                selected: false,
                onTap: () => onPick(q),
              ),
          ],
        ),
      ],
    );
  }
}

class _NoMatch extends StatelessWidget {
  const _NoMatch({required this.query});
  final String query;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.blur_on_rounded, size: 40, color: AppColors.lunaFaint),
        const SizedBox(height: AppSpacing.md),
        Text(
          context.l.movieNoMatch(query),
          textAlign: TextAlign.center,
          style: AppFonts.ui(size: AppFontSize.title, color: AppColors.lunaDim),
        ),
        const SizedBox(height: AppSpacing.lg),
        TextButton(
          onPressed: () => showAddMovieSheet(context, title: query),
          child: Text(
            context.l.movieAddByHand,
            style: AppFonts.ui(
              color: SunnyColors.alba,
              weight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchError extends StatelessWidget {
  const _SearchError({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final notConfigured = error is SearchNotConfigured;
    return Column(
      children: [
        Icon(
          notConfigured ? Icons.satellite_alt_rounded : Icons.cloud_off_rounded,
          size: 40,
          color: AppColors.lunaFaint,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          notConfigured ? l.searchNotConnected : l.movieSearchUnreachable,
          textAlign: TextAlign.center,
          style: AppFonts.ui(size: AppFontSize.title, color: AppColors.lunaDim),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          notConfigured
              ? l.movieSearchNotConnectedBody
              : l.searchUnreachableBody,
          textAlign: TextAlign.center,
          style: AppFonts.ui(color: AppColors.lunaFaint),
        ),
        // The technical reason, for whoever builds the app.
        if (error case SearchFailed(:final reason) when kDebugMode) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            reason.length > 80 ? '${reason.substring(0, 80)}…' : reason,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.micro,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        TextButton(
          onPressed: notConfigured ? () => showAddMovieSheet(context) : onRetry,
          child: Text(
            notConfigured ? l.movieAddByHand : l.retry,
            style: AppFonts.ui(color: SunnyColors.sol, weight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
