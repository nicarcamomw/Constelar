import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../navigation/app_shell.dart';
import '../../../state/movie_providers.dart';
import 'movie_quick_menu.dart';
import 'movie_sheets.dart';
import 'movie_visuals.dart';

/// Posters in a grid: three on a phone, more as the screen widens.
int posterColumns(double width) =>
    ((width + AppSpacing.md) / (118 + AppSpacing.md)).floor().clamp(3, 8);

/// A grid cell: the poster ([aspect] wide by tall, 2:3 by default), two
/// lines of title, one of caption.
double posterCellExtent(
  BuildContext context,
  double tile, {
  double aspect = 2 / 3,
}) {
  final scale = MediaQuery.textScalerOf(context);
  return tile / aspect +
      AppSpacing.sm +
      scale.scale(AppFontSize.body) * 1.2 * 2 +
      scale.scale(AppFontSize.caption) * 1.5 +
      4;
}

/// A list that goes on, as a grid: the next page comes as its end nears.
/// While another list's first page is coming, the last one stays, dimmed,
/// instead of the grid blinking away on every letter.
class PagedGrid<T> extends StatefulWidget {
  const PagedGrid({
    super.key,
    required this.paged,
    required this.label,
    required this.tile,
    required this.keyOf,
    required this.onMore,
    required this.onRetry,
    required this.error,
    this.visible,
    this.noMatch,
    this.end,
    this.note,
    this.aspect = 2 / 3,
    this.accent = SunnyColors.sol,
  });

  final Paged<T> paged;

  /// The posters' shape (width / height): 2:3 for films, IGDB's covers
  /// for games.
  final double aspect;

  /// The spinners' color.
  final Color accent;

  /// The section's name, over the grid.
  final Widget label;
  final Widget Function(BuildContext context, T item) tile;
  final Object Function(T item) keyOf;
  final VoidCallback onMore;
  final VoidCallback onRetry;

  /// What shows when the first page fails.
  final Widget Function(Object error) error;

  /// Which items show (the rest are hidden by a setting).
  final bool Function(T item)? visible;

  /// What shows when the whole list came and nothing is in it.
  final Widget? noMatch;

  /// After the last item, once everything came.
  final Widget? end;

  /// A line under the label, given how many are hidden.
  final Widget? Function(int hidden)? note;

  @override
  State<PagedGrid<T>> createState() => _PagedGridState<T>();
}

class _PagedGridState<T> extends State<PagedGrid<T>> {
  List<T>? _last;
  ScrollPosition? _position;
  bool _checking = false;

  /// How close to the end the next page is asked for.
  static const _ahead = 900.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = Scrollable.maybeOf(context)?.position;
    if (p != _position) {
      _position?.removeListener(_check);
      _position = p?..addListener(_check);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    super.dispose();
  }

  /// Near the end (or a list too short to scroll): the next page. Asked
  /// after the frame, never while one is being laid out.
  void _check() {
    if (_checking) return;
    _checking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      final p = _position;
      final s = widget.paged;
      if (!mounted || p == null || !p.hasContentDimensions) return;
      if (s.hasMore &&
          !s.loading &&
          s.error == null &&
          p.extentAfter < _ahead) {
        widget.onMore();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final paged = widget.paged;
    final fresh = paged.started ? paged.items : null;
    if (fresh != null) _last = fresh;
    final items = fresh ?? (paged.error == null ? _last : null);
    final stale = fresh == null && items != null;
    final visible = widget.visible;
    final shown = items == null || visible == null
        ? items
        : items.where(visible).toList();
    final hidden = (items?.length ?? 0) - (shown?.length ?? 0);
    final note = widget.note?.call(hidden);
    final clearance = navBarClearance(context);
    // What came may not fill the screen: maybe more is needed already.
    if (!stale) _check();

    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                widget.label,
                ?note,
                // A thin line while the next results come, over the last.
                // Only built while it shows: a hidden one would keep
                // ticking every frame.
                SizedBox(
                  height: 2,
                  child: stale
                      ? LinearProgressIndicator(
                          minHeight: 2,
                          color: widget.accent,
                          backgroundColor: Colors.transparent,
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
        if (paged.error != null && !paged.started)
          _message(widget.error(paged.error!), clearance)
        else if (shown == null)
          PosterSkeleton(aspect: widget.aspect)
        else if (shown.isEmpty && paged.done && widget.noMatch != null)
          _message(widget.noMatch!, clearance)
        else ...[
          SliverOpacity(opacity: stale ? 0.45 : 1, sliver: _grid(shown)),
          if (!stale)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                clearance,
              ),
              sliver: SliverToBoxAdapter(
                child: _ListEnd(
                  paged: paged,
                  onRetry: widget.onRetry,
                  end: widget.end,
                  accent: widget.accent,
                ),
              ),
            )
          else
            SliverToBoxAdapter(child: SizedBox(height: clearance)),
        ],
      ],
    );
  }

  Widget _message(Widget child, double clearance) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      AppSpacing.xxl,
      AppSpacing.page,
      clearance,
    ),
    sliver: SliverToBoxAdapter(child: child),
  );

  Widget _grid(List<T> items) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
    sliver: SliverLayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.crossAxisExtent;
        final cols = posterColumns(w);
        final tile = (w - (cols - 1) * AppSpacing.md) / cols;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: AppSpacing.lg,
            crossAxisSpacing: AppSpacing.md,
            mainAxisExtent: posterCellExtent(
              context,
              tile,
              aspect: widget.aspect,
            ),
          ),
          itemCount: items.length,
          itemBuilder: (context, i) {
            final item = items[i];
            final child = KeyedSubtree(
              key: ValueKey(widget.keyOf(item)),
              child: widget.tile(context, item),
            );
            // The first screenful arrives; later pages are already there
            // by the time they're scrolled to.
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

/// The end of the list so far: the next page coming, a retry, or the end.
class _ListEnd extends StatelessWidget {
  const _ListEnd({
    required this.paged,
    required this.onRetry,
    required this.accent,
    this.end,
  });

  final Paged<Object?> paged;
  final VoidCallback onRetry;
  final Color accent;
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final p = paged;
    if (p.error != null) {
      return Column(
        children: [
          Text(
            l.movieLoadMoreFailed,
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              l.retry,
              style: AppFonts.ui(color: accent, weight: FontWeight.w600),
            ),
          ),
        ],
      );
    }
    if (p.hasMore) {
      return Center(
        child: Semantics(
          label: l.movieLoadingMore,
          child: SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2, color: accent),
          ),
        ),
      );
    }
    return Column(
      children: [
        ?end,
        if (p.page > 1)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              l.movieEndOfList,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
          ),
      ],
    );
  }
}

/// Posters still on their way: the grid's shape, breathing.
class PosterSkeleton extends StatelessWidget {
  const PosterSkeleton({super.key, this.aspect = 2 / 3});

  /// The posters' shape, as in [PagedGrid.aspect].
  final double aspect;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      0,
      AppSpacing.page,
      navBarClearance(context),
    ),
    sliver: SliverLayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.crossAxisExtent;
        final cols = posterColumns(w);
        final tile = (w - (cols - 1) * AppSpacing.md) / cols;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: AppSpacing.lg,
            crossAxisSpacing: AppSpacing.md,
            mainAxisExtent: posterCellExtent(context, tile, aspect: aspect),
          ),
          itemCount: cols * 3,
          itemBuilder: (context, i) =>
              Semantics(
                    label: i == 0 ? context.l.movieSearchLoading : null,
                    child: const _SkeletonTile(),
                  )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .fade(
                    begin: 0.35,
                    end: 0.8,
                    delay: (i % cols * 120).ms,
                    duration: 900.ms,
                  ),
        );
      },
    ),
  );
}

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

/// A poster in a grid: poster, title, and the year with TMDB's score (or,
/// in someone's titles, the role they had). A mark if already yours, and
/// where it streams.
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
    final role = creditRole(l, result.role);
    final logos = ref.watch(searchLogosProvider)
        ? ref.watch(movieStreamingProvider(result.ref)).value ?? const []
        : const <WatchProvider>[];
    void open() {
      onOpen?.call();
      showMovieSheet(context, result);
    }

    // Held: where to keep it, right by the finger.
    void menu(Offset at) =>
        showMovieQuickMenu(context, result, at: at, onKept: onOpen);

    final caption = [
      if (result.year != null) '${result.year}',
      if (role != null)
        role
      // TMDB's score, as the sheet shows it.
      else if (rating != null && rating > 0)
        '$rating%',
    ].join(' · ');

    return Semantics(
      button: true,
      label: [
        result.title,
        if (result.isSeries) l.movieSeriesBadge,
        if (result.year != null) '${result.year}',
        ?role,
        if (rating != null && rating > 0) 'TMDB $rating%',
        if (owned != null) owned.status.label(l, series: result.isSeries),
        if (logos.isNotEmpty)
          l.movieStreamsOn(logos.map((p) => p.name).join(', ')),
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
                    if (logos.isNotEmpty)
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: StreamingLogos(providers: logos),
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
            if (caption.isNotEmpty)
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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

/// The services a title streams on, as their own logos (TMDB keeps them
/// current), small, over a poster's corner.
class StreamingLogos extends StatelessWidget {
  const StreamingLogos({super.key, required this.providers, this.size = 20});

  final List<WatchProvider> providers;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final p in providers.take(3))
            if (MovieResult.image(p.logo, 'w92') case final url?)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(size * 0.26),
                    boxShadow: const [
                      BoxShadow(color: Color(0x99000000), blurRadius: 4),
                    ],
                    border: Border.all(
                      color: const Color(0x55FFFFFF),
                      width: 0.6,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: CachedNetworkImage(
                    imageUrl: url,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    memCacheWidth: (size * dpr).round(),
                    fadeInDuration: AppMotion.normal,
                    errorWidget: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// A role in someone's titles: the character as TMDB names it, or the job
/// (which TMDB gives in English) in the app's language.
String? creditRole(AppLocalizations l, String? role) => switch (role) {
  null => null,
  'Director' || 'Co-Director' => l.personDeptDirecting,
  'Creator' => l.personRoleCreator,
  'Screenplay' ||
  'Writer' ||
  'Story' ||
  'Novel' ||
  'Teleplay' => l.personDeptWriting,
  'Producer' || 'Executive Producer' || 'Co-Producer' => l.personDeptProduction,
  'Original Music Composer' || 'Music' || 'Composer' => l.personDeptSound,
  'Director of Photography' => l.personDeptCamera,
  'Editor' => l.personDeptEditing,
  'Self' || 'Himself' || 'Herself' || 'Themselves' => l.personRoleSelf,
  _ => role,
};

/// Someone's department, in the app's language.
String personDepartment(AppLocalizations l, String? department) =>
    switch (department) {
      'acting' => l.personDeptActing,
      'directing' => l.personDeptDirecting,
      'writing' => l.personDeptWriting,
      'production' => l.personDeptProduction,
      'sound' => l.personDeptSound,
      'camera' => l.personDeptCamera,
      'editing' => l.personDeptEditing,
      _ => l.personDeptOther,
    };

/// Someone in the People grid: their photo as the poster, their name, what
/// they do and what they're known for.
class PersonTile extends StatelessWidget {
  const PersonTile({super.key, required this.person, this.onOpen});
  final PersonResult person;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final dept = personDepartment(l, person.department);
    final known = person.knownFor.firstOrNull;
    return Semantics(
      button: true,
      label: [person.name, dept, ...person.knownFor].join(', '),
      hint: l.personOpenHint,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () {
          onOpen?.call();
          context.push('/persona/${person.id}', extra: person);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: LayoutBuilder(
                builder: (context, c) => Hero(
                  tag: 'persona-${person.id}',
                  child: MoviePoster(
                    url: MovieResult.image(
                      person.photo,
                      c.maxWidth > 110 ? 'w342' : 'w185',
                    ),
                    title: person.name,
                    width: c.maxWidth,
                    glow: 0.1,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              person.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.ui(
                size: AppFontSize.body,
                weight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            Text(
              known == null ? dept : '$dept · $known',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

/// People a search found, in a row of round photos over the titles: one
/// tap to their movies and series.
class PeopleStrip extends StatelessWidget {
  const PeopleStrip({super.key, required this.people, this.onOpen});

  final List<PersonResult> people;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SizedBox(
      height: 118,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: people.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, i) {
          final p = people[i];
          final photo = MovieResult.image(p.photo, 'w185');
          final dept = personDepartment(l, p.department);
          return Semantics(
            button: true,
            label: '${p.name}, $dept',
            hint: l.personOpenHint,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () {
                onOpen?.call();
                context.push('/persona/${p.id}', extra: p);
              },
              child: SizedBox(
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
                              movieInitials(p.name),
                              style: AppFonts.ui(weight: FontWeight.w600),
                            )
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      p.name,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        weight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      dept,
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
              ),
            ),
          );
        },
      ),
    );
  }
}

/// "Dirigida por Christopher Nolan" (a series: "Creada por..."), each name
/// TMDB knows a tap away from their titles.
class MakersLine extends StatelessWidget {
  const MakersLine({
    super.key,
    required this.series,
    required this.names,
    this.makers = const [],
  });

  final bool series;
  final List<String> names;

  /// The same people with their TMDB ids (the details'), when known.
  final List<CastMember> makers;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    const mark = '\u0001';
    final template = series ? l.movieCreatedBy(mark) : l.movieDirectedBy(mark);
    final at = template.indexOf(mark);
    final style = AppFonts.ui(color: AppColors.lunaDim);
    final ids = {
      for (final m in makers)
        if (m.id != null) m.name: m,
    };
    return Wrap(
      children: [
        if (at > 0) Text(template.substring(0, at), style: style),
        for (final (i, name) in names.indexed) ...[
          if (ids[name] case final m?)
            Semantics(
              link: true,
              hint: l.personOpenHint,
              child: GestureDetector(
                onTap: () => context.push(
                  '/persona/${m.id}',
                  extra: PersonResult(id: m.id!, name: name, photo: m.photo),
                ),
                child: Text(
                  name,
                  style: AppFonts.ui(
                    color: SunnyColors.alba,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            Text(name, style: style),
          if (i < names.length - 1) Text(', ', style: style),
        ],
        if (at + 1 < template.length)
          Text(template.substring(at + 1), style: style),
      ],
    );
  }
}
