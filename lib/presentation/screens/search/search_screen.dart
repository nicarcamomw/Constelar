import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/remote/game_search_service.dart';
import '../../../domain/entities/game_result.dart';
import '../../navigation/app_shell.dart';
import '../../state/search_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/game/platform_icons.dart';
import '../../../domain/entities/game_filters.dart';
import '../sunny/movies/movie_grid.dart' show PagedGrid, posterColumns;
import 'search_filters.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../widgets/glass/glass_controls.dart';
import '../library/add_game_sheet.dart';
import 'result_sheet.dart';
import '../../../l10n/l10n.dart';

/// Buscar: any game in IGDB, one tap from the library.
///
/// Typing only rebuilds the field: the grid follows the search itself,
/// which changes once the fingers pause. While the next results come, the
/// last ones stay, dimmed, instead of the grid blinking away.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  /// The last list shown, kept on screen while the next one comes.
  List<GameResult>? _shown;

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(gameFeedProvider);
    final browsing = feed.query.isNotEmpty || !feed.filters.isEmpty;
    final top = MediaQuery.paddingOf(context).top;
    final header = SliverPadding(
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
              context.l.navSearch,
              style: AppFonts.display(size: AppFontSize.display),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.l.searchSubtitle,
              style: AppFonts.ui(color: AppColors.lunaDim),
            ),
            const SizedBox(height: AppSpacing.lg),
            const _SearchField(),
            const SizedBox(height: AppSpacing.md),
            const SearchFilterBar(),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        header,
        if (browsing)
          _Browse(feed: feed)
        else ...[
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
            sliver: SliverToBoxAdapter(child: _RecentSearches()),
          ),
          ..._trending(context),
        ],
      ],
    );
  }

  /// What shines this year: the screen before any word or filter.
  List<Widget> _trending(BuildContext context) {
    final results = ref.watch(trendingProvider);
    final fresh = switch (results) {
      AsyncData(:final value) when !results.isLoading => value,
      _ => null,
    };
    if (fresh != null) _shown = fresh;
    final stale = fresh == null && results.isLoading ? _shown : null;
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionLabel(context.l.searchTrending),
              SizedBox(
                height: 2,
                child: stale == null
                    ? null
                    : const LinearProgressIndicator(
                        minHeight: 2,
                        color: AppColors.seron,
                        backgroundColor: Colors.transparent,
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
      if (stale != null && stale.isNotEmpty)
        SliverOpacity(opacity: 0.45, sliver: _grid(context, stale))
      else
        ...switch (results) {
          AsyncData(:final value) => [_grid(context, value)],
          AsyncError(:final error) => [
            _message(context, _SearchError(error: error, onRetry: _retry)),
          ],
          _ => [_message(context, const _Loading())],
        },
    ];
  }

  void _retry() {
    ref.invalidate(trendingProvider);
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

  Widget _grid(BuildContext context, List<GameResult> games) {
    final consoles = ref.watch(searchConsolesProvider);
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        navBarClearance(context),
      ),
      // Each tile is as tall as its cover plus two lines of title and the
      // year, at whatever text size the phone uses. More columns on a
      // tablet.
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.crossAxisExtent;
          final cols = posterColumns(w);
          final scale = MediaQuery.textScalerOf(context);
          final tile = (w - (cols - 1) * AppSpacing.md) / cols;
          final extent =
              tile / kCoverAspect +
              AppSpacing.sm +
              scale.scale(AppFontSize.body) * 1.2 * 2 +
              scale.scale(AppFontSize.caption) * 1.5 +
              4;
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: AppSpacing.lg,
              crossAxisSpacing: AppSpacing.md,
              mainAxisExtent: extent,
            ),
            itemCount: games.length + 1,
            itemBuilder: (context, i) {
              if (i == games.length) return const _ManualTile();
              final child = ResultTile(
                result: games[i],
                consoles: consoles,
                key: ValueKey(games[i].id),
              );
              // Only the first screenful arrives with a flourish.
              if (i >= 12) return child;
              return child
                  .animate(delay: (i * 35).ms)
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

/// The search field on its own: a letter rebuilds only this.
class _SearchField extends ConsumerStatefulWidget {
  const _SearchField();

  @override
  ConsumerState<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<_SearchField> {
  // Made in initState, not lazily: a lazy one could first be touched in
  // dispose, when ref is gone.
  late final TextEditingController _controller;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(searchTextProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final empty = ref.watch(searchTextProvider.select((t) => t.isEmpty));
    ref.listen(searchFocusProvider, (_, _) => _focus.requestFocus());
    final text = ref.read(searchTextProvider.notifier);
    ref.listen(searchPickProvider, (_, q) {
      if (q == null) return;
      _controller.text = q;
      _controller.selection = TextSelection.collapsed(offset: q.length);
      text.setNow(q);
    });
    return GlassTextField(
      controller: _controller,
      focusNode: _focus,
      hint: context.l.gameName,
      icon: Icons.travel_explore_rounded,
      textInputAction: TextInputAction.search,
      textCapitalization: TextCapitalization.none,
      onChanged: text.set,
      onSubmitted: text.setNow,
      suffix: empty
          ? null
          : IconButton(
              icon: const Icon(
                Icons.close_rounded,
                size: 18,
                color: AppColors.lunaFaint,
              ),
              onPressed: () {
                _controller.clear();
                text.setNow('');
              },
            ),
    );
  }
}

/// A poster in the grid: cover, title, year and the consoles it's on. A
/// check if already yours.
class ResultTile extends ConsumerWidget {
  const ResultTile({
    super.key,
    required this.result,
    this.consoles = true,
    this.onOpen,
  });
  final GameResult result;

  /// Called when it's opened (Buscar remembers the search then).
  final VoidCallback? onOpen;

  /// Show the console marks next to the year (a Perfil setting).
  final bool consoles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = ref.watch(libraryByIgdbProvider)[result.id];
    return GestureDetector(
      onTap: () {
        onOpen?.call();
        showResultSheet(context, result);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: kCoverAspect,
            child: LayoutBuilder(
              builder: (context, c) => Stack(
                children: [
                  ResultCover(result: result, width: c.maxWidth),
                  if (owned != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.vacio.withValues(alpha: 0.7),
                          border: Border.all(color: owned.status.color),
                        ),
                        child: Icon(
                          owned.status.icon,
                          size: 12,
                          color: owned.status.color,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            result.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(
              size: AppFontSize.body,
              weight: FontWeight.w600,
              height: 1.2,
            ),
          ),
          Row(
            children: [
              if (result.year != null)
                Text(
                  '${result.year}',
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
              const Spacer(),
              if (consoles)
                PlatformIcons(
                  families: PlatformFamily.ofAll(result.platforms),
                  size: 11,
                  color: AppColors.lunaDim,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A result's cover with Constelar's frame and glow.
class ResultCover extends StatelessWidget {
  const ResultCover({super.key, required this.result, required this.width});
  final GameResult result;
  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width / kCoverAspect;
    final initials = result.name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((w) => w[0])
        .join()
        .toUpperCase();
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width * 0.1),
        gradient: const RadialGradient(
          center: Alignment(-0.4, -0.6),
          radius: 1.25,
          colors: [AppColors.nebulosa, AppColors.abismo, AppColors.vacio],
        ),
        border: Border.all(color: const Color(0x33FFFFFF)),
        boxShadow: [
          BoxShadow(
            color: AppColors.seron.withValues(alpha: 0.18),
            blurRadius: 18,
            spreadRadius: -6,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: CoverImage(
        url: result.coverUrl(
          size: width > 90 ? 't_cover_big_2x' : 't_cover_big',
        ),
        initials: initials,
        width: width,
        height: height,
      ),
    );
  }
}

class _ManualTile extends StatelessWidget {
  const _ManualTile();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showAddGameSheet(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: kCoverAspect,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.astral.withValues(alpha: 0.5),
                ),
                color: AppColors.astral.withValues(alpha: 0.06),
              ),
              child: const Center(
                child: Icon(Icons.edit_rounded, color: AppColors.astral),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.l.notHereAddByHand,
            maxLines: 2,
            style: AppFonts.ui(
              size: AppFontSize.body,
              color: AppColors.astral,
              weight: FontWeight.w500,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Words, filters or both: what IGDB finds, page by page as the grid
/// nears its end.
class _Browse extends ConsumerWidget {
  const _Browse({required this.feed});
  final GameFeed feed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final paged = ref.watch(gameBrowsePagesProvider(feed));
    final notifier = ref.read(gameBrowsePagesProvider(feed).notifier);
    final hide = ref.watch(gameSearchHideOwnedProvider);
    final owned = ref.watch(libraryByIgdbProvider);
    final consoles = ref.watch(searchConsolesProvider);
    final query = feed.query;
    void remember() => rememberGameSearch(ref, ref.read(searchTextProvider));
    return PagedGrid<GameResult>(
      paged: paged,
      aspect: kCoverAspect,
      accent: AppColors.seron,
      label: SectionLabel(
        query.isNotEmpty ? l.searchResults : l.searchExploring,
        trailing: feed.filters.isEmpty
            ? null
            : TextButton(
                onPressed: () => ref.read(gameFiltersProvider.notifier).clear(),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppColors.astral,
                ),
                child: Text(l.filtersClear),
              ),
      ),
      keyOf: (r) => r.id,
      tile: (context, r) =>
          ResultTile(result: r, consoles: consoles, onOpen: remember),
      visible: hide ? (r) => owned[r.id] == null : null,
      note: (hidden) => hidden == 0
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                l.searchHiddenOwned(hidden),
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaFaint,
                ),
              ),
            ),
      onMore: notifier.more,
      onRetry: notifier.retry,
      error: (e) => _SearchError(error: e, onRetry: notifier.retry),
      noMatch: _NoMatch(query: query, filtered: !feed.filters.isEmpty),
      end: TextButton.icon(
        onPressed: () => showAddGameSheet(context),
        icon: const Icon(Icons.edit_rounded, size: 18, color: AppColors.astral),
        label: Text(
          l.notHereAddByHand,
          style: AppFonts.ui(color: AppColors.astral, weight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// The last searches that led somewhere: one tap searches again.
class _RecentSearches extends ConsumerWidget {
  const _RecentSearches();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final recent = ref.watch(gameRecentSearchesProvider).value ?? const [];
    if (recent.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(
            l.movieRecentSearches,
            trailing: TextButton(
              onPressed: () => forgetGameSearches(ref),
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
                  color: AppColors.astral,
                  selected: false,
                  onTap: () => ref.read(searchPickProvider.notifier).pick(q),
                ),
            ],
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
        color: AppColors.seron,
      ),
    ),
  );
}

class _NoMatch extends ConsumerWidget {
  const _NoMatch({required this.query, this.filtered = false});
  final String query;

  /// Filters are on: maybe they're what leaves nothing.
  final bool filtered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        const Icon(Icons.blur_on_rounded, size: 40, color: AppColors.lunaFaint),
        const SizedBox(height: AppSpacing.md),
        Text(
          query.isEmpty
              ? context.l.searchNothingFiltered
              : context.l.noWorldNamed(query),
          textAlign: TextAlign.center,
          style: AppFonts.ui(size: AppFontSize.title, color: AppColors.lunaDim),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (filtered)
          TextButton(
            onPressed: () => ref.read(gameFiltersProvider.notifier).clear(),
            child: Text(
              context.l.filtersClear,
              style: AppFonts.ui(
                color: AppColors.seron,
                weight: FontWeight.w600,
              ),
            ),
          ),
        TextButton(
          onPressed: () => showAddGameSheet(context),
          child: Text(
            context.l.addItByHand,
            style: AppFonts.ui(
              color: AppColors.astral,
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
          notConfigured
              ? context.l.searchNotConnected
              : context.l.searchUnreachable,
          textAlign: TextAlign.center,
          style: AppFonts.ui(size: AppFontSize.title, color: AppColors.lunaDim),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          notConfigured
              ? context.l.searchNotConnectedBody
              : context.l.searchUnreachableBody,
          textAlign: TextAlign.center,
          style: AppFonts.ui(color: AppColors.lunaFaint),
        ),
        // What went wrong, small: helps tell a timeout from a broken server.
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
          onPressed: notConfigured ? () => showAddGameSheet(context) : onRetry,
          child: Text(
            notConfigured ? context.l.addByHand : context.l.retry,
            style: AppFonts.ui(color: AppColors.seron, weight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
