import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../widgets/arrive.dart';
import '../../../widgets/net_image.dart';
import '../../../widgets/pressable.dart';
import '../../../../domain/stats/insights.dart' show Bar;
import '../../../../domain/sunny/cine_stats.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/library_providers.dart' show clockProvider;
import '../../../state/movie_providers.dart';
import '../../../state/seron_providers.dart';
import '../../../widgets/glass/glass.dart';
import '../../../widgets/glass/glass_controls.dart';
import '../../../widgets/stats/charts.dart';
import 'movie_visuals.dart';

/// Sunny's cinema, read as numbers. Only while someone looks: it reads
/// the whole Solen ledger.
final cineStatsProvider = Provider.autoDispose<CineStats>(
  (ref) => CineStats.of(
    ref.watch(moviesProvider).value ?? const [],
    ref.watch(solenEntriesProvider).value ?? const [],
    ref.watch(clockProvider)(),
  ),
);

/// The little the profile's card says: films seen and hours watched,
/// quiet unless those change.
final cineGlimpseProvider = Provider<({int seen, double hours, bool empty})>((
  ref,
) {
  var seen = 0, series = 0, episodes = 0, minutes = 0;
  for (final m in ref.watch(moviesProvider).value ?? const <Movie>[]) {
    minutes += m.minutesWatched;
    if (m.isSeries) episodes += m.episodesSeen;
    if (m.status.isSeen) m.isSeries ? series++ : seen++;
  }
  return (
    seen: seen,
    hours: minutes / 60,
    empty: seen == 0 && series == 0 && episodes == 0,
  );
});

class CineStatsScreen extends ConsumerWidget {
  const CineStatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(cineStatsProvider);
    return Scaffold(
      backgroundColor: SunnyColors.ocaso,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // A low sun's glow behind the numbers.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -1.1),
                radius: 1.3,
                colors: [Color(0x55FF7A2F), Color(0x00FF7A2F)],
              ),
            ),
          ),
          if (s.isEmpty) const _Empty() else _Body(s: s),
          const TopScrim(color: SunnyColors.ocaso, firm: true),
          ScreenTopBar(title: context.l.cineStatsTitle),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.s});
  final CineStats s;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final statuses = [
      for (final st in MovieStatus.values)
        if ((s.statuses[st] ?? 0) > 0) st,
    ];
    final parts = <Widget>[
      _Hero(s: s),
      if (s.favorite != null || s.longest != null) _Named(s: s),
      _Section(
        title: l.cineStatsByMonth,
        child: MonthColumns(
          bars: s.viewingsByMonth,
          count: l.cineStatsViewings,
          color: SunnyColors.sol,
        ),
      ),
      if (s.minutesByGenre.isNotEmpty)
        _Section(
          title: l.cineStatsGenres,
          note: l.cineStatsGenresNote,
          child: HBarChart(
            bars: [
              for (final b in s.minutesByGenre)
                Bar(
                  b.label == CineStats.others
                      ? l.statsOthers
                      : movieGenreName(l, b.label),
                  b.value / 60,
                ),
            ],
            format: formatHours,
            color: SunnyColors.solDeep,
            semanticsLabel: l.cineStatsGenres,
          ),
        ),
      if (s.decades.length > 1)
        _Section(
          title: l.cineStatsDecades,
          child: ColumnsChart(
            values: [for (final b in s.decades) b.value],
            tick: (i) => s.decades[i].label,
            header: (i) =>
                '${l.cineStatsDecade(s.decades[i].label)}: '
                '${s.decades[i].value.round()}',
            semantics: (header) => '${l.cineStatsDecadesA11y}. $header',
            color: SunnyColors.sol,
          ),
        ),
      if (s.directors.isNotEmpty)
        _Section(
          title: l.cineStatsDirectors,
          child: HBarChart(
            bars: s.directors,
            format: (v) => '${v.round()}',
            color: SunnyColors.alba,
            semanticsLabel: l.cineStatsDirectorsA11y,
          ),
        ),
      if (statuses.isNotEmpty)
        _Section(
          title: l.cineStatsByStatus,
          child: SegmentBar(
            semanticsLabel: l.cineStatsByStatusA11y,
            parts: [
              for (final st in statuses)
                (
                  label: st.label(l),
                  count: s.statuses[st]!,
                  color: st.color,
                  icon: st.icon,
                ),
            ],
          ),
        ),
      if (s.solenBySource.isNotEmpty)
        _Section(
          title: l.cineStatsSolen,
          child: HBarChart(
            bars: [
              for (final (src, v) in s.solenBySource)
                Bar(l.seronSource(src), v.toDouble()),
            ],
            format: (v) => formatSeron(v.round()),
            color: SunnyColors.corazon,
            semanticsLabel: l.cineStatsSolenA11y,
          ),
        ),
    ];
    final children = [
      for (final (i, part) in parts.indexed)
        Settling(
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: part,
          ),
        ),
    ];

    // What's below is built ahead, a stretch per quiet frame once the page
    // is in: scrolled to, it only has to grow.
    return AheadOfScroll(
      reach: 2400,
      builder: (context, ahead) => ListView(
        scrollCacheExtent: ahead,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          MediaQuery.paddingOf(context).top + 72,
          AppSpacing.page,
          MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
        ),
        children: children,
      ),
    );
  }
}

/// The figure of the page, over a sun coming up behind it: the hours. Under
/// it, what they went on.
class _Hero extends StatelessWidget {
  const _Hero({required this.s});
  final CineStats s;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final series = s.seriesFinished > 0 || s.episodesSeen > 0;
    final days = s.hours ~/ 24;
    final figures = [
      (
        s.moviesSeen,
        l.cineStatsMovies(s.moviesSeen),
        Icons.movie_rounded,
        SunnyColors.sol,
      ),
      if (series) ...[
        (
          s.episodesSeen,
          l.cineStatsEpisodes(s.episodesSeen),
          Icons.play_circle_rounded,
          SunnyColors.alba,
        ),
        (
          s.seriesFinished,
          l.cineStatsSeries(s.seriesFinished),
          Icons.live_tv_rounded,
          SunnyColors.lavanda,
        ),
      ],
      if (s.rewatches > 0)
        (
          s.rewatches,
          l.cineStatsAgain(s.rewatches),
          Icons.replay_rounded,
          SunnyColors.corazon,
        ),
    ];
    final big = AppFonts.display(
      size: 60,
      weight: FontWeight.w600,
    ).copyWith(height: 1.1, fontFeatures: const [FontFeature.tabularFigures()]);
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.45,
      padding: EdgeInsets.zero,
      child: GrowOnSight(
        duration: const Duration(milliseconds: 1100),
        withPage: true,
        builder: (context, grown) => ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: CustomPaint(
            painter: _SunBehind(grown),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xxl,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    label: '${formatHours(s.hours)} ${l.cineStatsHours}',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Its room from the start: counting up moves
                              // nothing around it.
                              Visibility.maintain(
                                visible: false,
                                child: Text(formatHours(s.hours), style: big),
                              ),
                              AnimatedBuilder(
                                animation: grown,
                                builder: (context, _) => Text(
                                  formatHours(_counted(s.hours, grown.value)),
                                  style: big,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          l.cineStatsHours,
                          textAlign: TextAlign.center,
                          style: AppFonts.ui(
                            size: AppFontSize.title,
                            color: AppColors.luna.withValues(alpha: 0.85),
                          ),
                        ),
                        if (days > 0) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l.cineStatsDays(days),
                            textAlign: TextAlign.center,
                            style: AppFonts.ui(color: SunnyColors.sol),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  _Figures(figures),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Whole on the way, exact at the end.
  static double _counted(double hours, double t) =>
      t >= 1 ? hours : (hours * t).floorToDouble();
}

/// A sun low behind the figure, coming up as it counts.
class _SunBehind extends CustomPainter {
  _SunBehind(this.grown) : super(repaint: grown);
  final Animation<double> grown;

  @override
  void paint(Canvas canvas, Size size) {
    final t = grown.value;
    final center = Offset(size.width / 2, 84 + 40 * (1 - t));
    void disc(double r, List<Color> colors, List<double> stops) =>
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..shader = RadialGradient(
              colors: colors,
              stops: stops,
            ).createShader(Rect.fromCircle(center: center, radius: r)),
        );
    disc(
      190,
      [
        SunnyColors.solDeep.withValues(alpha: 0.42 * t),
        SunnyColors.alba.withValues(alpha: 0.12 * t),
        SunnyColors.alba.withValues(alpha: 0),
      ],
      const [0, 0.55, 1],
    );
    // Its rings, wider and fainter outward.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      ring.color = SunnyColors.sol.withValues(alpha: (0.22 - 0.06 * i) * t);
      canvas.drawCircle(center, (84 + 34 * i) * (0.85 + 0.15 * t), ring);
    }
  }

  @override
  bool shouldRepaint(_SunBehind old) => old.grown != grown;
}

/// The figures side by side, or in two rows where they don't fit.
class _Figures extends StatelessWidget {
  const _Figures(this.figures);
  final List<(int, String, IconData, Color)> figures;

  @override
  Widget build(BuildContext context) {
    final letters = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, c) {
        final across = c.maxWidth / figures.length >= 76 * letters
            ? figures.length
            : 2;
        final width = c.maxWidth / across;
        return Wrap(
          alignment: WrapAlignment.center,
          runSpacing: AppSpacing.lg,
          children: [
            for (final (n, label, icon, color) in figures)
              SizedBox(
                width: width,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: [
                      Icon(icon, size: 18, color: color),
                      const SizedBox(height: AppSpacing.xs),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          NumberFormat(
                            '#,##0',
                            Intl.getCurrentLocale(),
                          ).format(n),
                          style: AppFonts.display(
                            size: AppFontSize.headline,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaDim,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The works worth naming, the favorite and the longest: two posters side
/// by side; one alone (or with large letters), a card across.
class _Named extends StatelessWidget {
  const _Named({required this.s});
  final CineStats s;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final average = s.averageRating;
    final favorite = s.favorite, longest = s.longest;
    final mean = average == null
        ? null
        : '${l.statsAverageRating}: '
              '${NumberFormat('0.0', Intl.getCurrentLocale()).format(average)} / 5';
    final letters = MediaQuery.textScalerOf(context).scale(1);
    if (favorite != null &&
        longest != null &&
        favorite.id != longest.id &&
        letters <= 1.3) {
      return Row(
        children: [
          Expanded(
            child: _Poster(
              title: l.cineStatsFavorite,
              movie: favorite,
              line: SunRow(rating: favorite.rating!, size: 13),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _Poster(
              title: l.cineStatsLongest,
              movie: longest,
              line: Text(
                formatRuntime(l, longest.runtime!),
                style: AppFonts.ui(
                  size: AppFontSize.body,
                  color: AppColors.luna.withValues(alpha: 0.85),
                ),
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        if (favorite != null)
          _Highlight(title: l.cineStatsFavorite, movie: favorite, line: mean),
        if (longest != null && longest.id != favorite?.id) ...[
          if (favorite != null) const SizedBox(height: AppSpacing.md),
          _Highlight(
            title: l.cineStatsLongest,
            movie: longest,
            line: formatRuntime(l, longest.runtime!),
          ),
        ],
      ],
    );
  }
}

/// A work as its poster, whole, what it's here for at its foot.
class _Poster extends StatelessWidget {
  const _Poster({required this.title, required this.movie, required this.line});
  final String title;
  final Movie movie;
  final Widget line;

  @override
  Widget build(BuildContext context) {
    final url = MovieResult.image(movie.poster, 'w342');
    return Semantics(
      button: true,
      label: '$title: ${movie.title}',
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.card,
        onTap: () => context.push('/pelicula/${Uri.encodeComponent(movie.id)}'),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: AspectRatio(
            aspectRatio: 0.78,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [SunnyColors.arrebol, SunnyColors.penumbra],
                    ),
                  ),
                ),
                if (url == null)
                  const Icon(
                    Icons.movie_rounded,
                    size: 40,
                    color: AppColors.lunaFaint,
                  )
                else
                  NetImage(
                    url: url,
                    decodeWidth: 342,
                    alignment: Alignment.topCenter,
                    filterQuality: FilterQuality.medium,
                  ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x000B0609),
                        Color(0x990B0609),
                        Color(0xF20B0609),
                      ],
                      stops: [0.3, 0.6, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  bottom: AppSpacing.md,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title.toUpperCase(),
                        maxLines: 2,
                        style: AppFonts.label(color: SunnyColors.sol),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        movie.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.ui(
                          size: AppFontSize.title,
                          weight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      line,
                    ],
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

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.note});
  final String title;
  final String? note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.12,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: AppFonts.label(color: SunnyColors.sol),
          ),
          if (note != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              note!,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

/// One work worth naming: the favorite, the longest.
class _Highlight extends StatelessWidget {
  const _Highlight({required this.title, required this.movie, this.line});
  final String title;
  final Movie movie;
  final String? line;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.2,
      padding: const EdgeInsets.all(AppSpacing.xl),
      onTap: () => context.push('/pelicula/${Uri.encodeComponent(movie.id)}'),
      child: Row(
        children: [
          MoviePoster(
            url: MovieResult.image(movie.poster, 'w185'),
            title: movie.title,
            width: 60,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: AppFonts.label(color: SunnyColors.sol),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  movie.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.titleLg,
                    weight: FontWeight.w600,
                  ),
                ),
                if (movie.rating != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: SunRow(rating: movie.rating!, size: 15),
                  ),
                if (line != null)
                  Text(line!, style: AppFonts.ui(color: AppColors.lunaDim)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: GlassCard(
          tint: SunnyColors.sol,
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.insights_rounded,
                size: 44,
                color: SunnyColors.sol,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l.cineStatsEmpty,
                textAlign: TextAlign.center,
                style: AppFonts.display(size: AppFontSize.headline),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l.cineStatsEmptyBody,
                textAlign: TextAlign.center,
                style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
              ),
              const SizedBox(height: AppSpacing.xl),
              SunButton(
                label: l.movieGoSearch,
                icon: Icons.travel_explore_rounded,
                onPressed: () => context.go('/buscar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
