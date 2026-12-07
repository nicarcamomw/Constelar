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
    final text = ref.watch(movieSearchTextProvider).trim();
    final searching = text.length >= 2;
    final kind = ref.watch(movieSearchKindProvider);
    final results =
        (searching
                ? ref.watch(movieSearchResultsProvider)
                : ref.watch(movieTrendingProvider))
            .whenData(
              (list) => kind == null
                  ? list
                  : list?.where((r) => r.isSeries == kind).toList(),
            );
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
                  suffix: text.isEmpty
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
                const SizedBox(height: AppSpacing.lg),
                SectionLabel(searching ? l.searchResults : l.movieTrending),
              ],
            ),
          ),
        ),
        ...switch (results) {
          AsyncData(:final value) when value != null && value.isEmpty => [
            _message(context, _NoMatch(query: text)),
          ],
          AsyncData(:final value) when value != null => [_grid(context, value)],
          AsyncError(:final error) => [
            _message(context, _SearchError(error: error, onRetry: _retry)),
          ],
          _ => [_message(context, const _Loading())],
        },
      ],
    );
  }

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
              return MovieTile(result: movies[i], key: ValueKey(movies[i].id))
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
  const MovieTile({super.key, required this.result});
  final MovieResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = ref.watch(ownedMovieProvider)(result);
    return Semantics(
      button: true,
      label: [
        result.title,
        if (result.isSeries) context.l.movieSeriesBadge,
        if (result.year != null) '${result.year}',
        if (owned != null)
          owned.status.label(context.l, series: result.isSeries),
      ].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => showMovieSheet(context, result),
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
            if (result.year != null)
              Text(
                '${result.year}',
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
    return GestureDetector(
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
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Center(
    child: SizedBox.square(
      dimension: 28,
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        color: SunnyColors.sol,
      ),
    ),
  );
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
        if (error case SearchFailed(:final reason)) ...[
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
