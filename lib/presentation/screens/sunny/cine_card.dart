import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/seron.dart';
import '../../../domain/sunny/movie.dart';
import '../../../domain/sunny/movie_query.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart' show todayProvider;
import '../../state/movie_providers.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glow.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/pressable.dart';
import 'movies/movie_visuals.dart';
import 'movies/tonight_sheet.dart';

/// Inicio's window onto Sunny's cinema: its numbers, the week's suns, the
/// latest movies, and a way in. What's under way has its own place below
/// (Viendo ahora).
class CineCard extends ConsumerWidget {
  const CineCard({super.key});

  /// What lights a day in the week: something seen, not merely kept.
  static const _seeing = {
    SeronSource.solenVista,
    SeronSource.solenRevista,
    SeronSource.solenEpisodios,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final loaded = ref.watch(moviesProvider).value;
    final movies = loaded ?? const <Movie>[];
    final stats = ref.watch(movieStatsProvider);
    final today = ref.watch(todayProvider);
    final solen = ref.watch(solenEntriesProvider).value ?? const [];

    // Days back from today, by the calendar (a summer-time night is no
    // shorter a day).
    int ago(DateTime at) => DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime.utc(at.year, at.month, at.day)).inDays;
    var lit = 0, weekSolen = 0;
    for (final e in solen) {
      final d = ago(e.at);
      if (d < 0 || d >= _week) continue;
      weekSolen += e.amount;
      if (_seeing.contains(e.source)) lit |= 1 << d;
    }
    for (final m in movies) {
      for (final v in m.viewings) {
        final d = ago(v);
        if (d >= 0 && d < _week) lit |= 1 << d;
      }
    }

    final recent = [...movies]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final toSee = [
      for (final m in movies)
        if (m.status == MovieStatus.porVer) m,
    ];
    final full = loaded != null && movies.isNotEmpty;

    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.6,
      // With movies its last line is a text button, which brings its own
      // air below.
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        full ? AppSpacing.sm : AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${l.sunnyTitle} · ${l.sunnyEpithet}'.toUpperCase(),
            textAlign: TextAlign.center,
            style: AppFonts.label(color: SunnyColors.sol),
          ),
          const SizedBox(height: AppSpacing.md),
          // Still coming from the phone: its shape, not "empty".
          if (loaded == null) ...[
            const Center(child: LoadingBlock(width: 220, height: 54)),
            const SizedBox(height: AppSpacing.lg),
            const TextSkeleton(lines: 2),
          ] else if (movies.isEmpty)
            const _Empty()
          else ...[
            _Numbers(stats: stats),
            if (stats.topGenre != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l.movieTopGenre(movieGenreName(l, stats.topGenre!)),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaFaint,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            _Heading(
              l.thisWeek,
              trailing: weekSolen > 0
                  ? IconLabel(
                      l.cineWeekSolen(weekSolen),
                      icon: Icons.wb_sunny_rounded,
                      color: SunnyColors.sol,
                      size: AppFontSize.caption,
                    )
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            _Week(lit: lit, today: today),
            if (lit == 0) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l.cineWeekQuiet,
                textAlign: TextAlign.center,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaFaint,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            _Heading(l.cineRecent),
            const SizedBox(height: AppSpacing.md),
            _Recent(movies: recent),
            if (toSee.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: SunButton(
                  label: l.movieTonight,
                  icon: Icons.casino_rounded,
                  onPressed: () => showTonightSheet(context, toSee),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: TextButton(
                onPressed: () => context.go('/biblioteca'),
                child: IconLabel(
                  l.navLibrary,
                  icon: Icons.arrow_forward_rounded,
                  color: SunnyColors.sol,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

const _week = 7;

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      children: [
        GlowText(
          l.movieLibraryEmpty,
          textAlign: TextAlign.center,
          style: AppFonts.display(size: AppFontSize.headline),
          glow: SunnyColors.sol.withValues(alpha: 0.55),
          blur: 24,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l.sunnyWakingBody,
          textAlign: TextAlign.center,
          style: AppFonts.ui(
            size: AppFontSize.bodyLg,
            color: AppColors.lunaDim,
            height: 1.45,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SunButton(
          label: l.movieGoSearch,
          icon: Icons.travel_explore_rounded,
          onPressed: () => context.go('/buscar'),
        ),
      ],
    );
  }
}

/// A section's small caps, with something at its other end.
class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          text.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppFonts.label(),
        ),
      ),
      ?trailing,
    ],
  );
}

/// Seen, hours, to see: three numbers that count up to themselves, and
/// open the cinema in numbers.
class _Numbers extends StatelessWidget {
  const _Numbers({required this.stats});
  final MovieStats stats;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final hours = stats.minutes / 60;
    final locale = Localizations.localeOf(context).toLanguageTag();
    // Under ten, the tenth still says something; past it, it's noise.
    final format = NumberFormat(hours < 10 ? '0.#' : '#,##0', locale);
    String whole(double v) => NumberFormat('#,##0', locale).format(v.round());
    final divider = Container(
      width: 1,
      height: 36,
      color: AppColors.luna.withValues(alpha: 0.1),
    );
    return Semantics(
      button: true,
      label:
          '${stats.seen} ${l.movieStatSeen} · ${format.format(hours)} '
          '${l.movieStatHours} · ${stats.toSee} ${l.movieStatToSee}',
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: () => context.push('/cine'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              _Number(
                value: stats.seen.toDouble(),
                show: whole,
                label: l.movieStatSeen,
                icon: Icons.wb_sunny_rounded,
                color: SunnyColors.sol,
              ),
              divider,
              _Number(
                value: hours,
                show: (v) => v <= 0 ? '0' : format.format(v),
                label: l.movieStatHours,
                icon: Icons.schedule_rounded,
                color: SunnyColors.alba,
              ),
              divider,
              _Number(
                value: stats.toSee.toDouble(),
                show: whole,
                label: l.movieStatToSee,
                icon: Icons.bookmark_rounded,
                color: SunnyColors.lavanda,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number({
    required this.value,
    required this.show,
    required this.label,
    required this.icon,
    required this.color,
  });

  final double value;
  final String Function(double) show;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: AppSpacing.xs),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: still ? value : 0, end: value),
            duration: still ? Duration.zero : const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              show(v),
              maxLines: 1,
              style: AppFonts.display(size: AppFontSize.headline)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaDim,
            ),
          ),
        ],
      ),
    );
  }
}

/// The last seven days, today last: a sun on each day something was seen.
/// They light one after another as the card arrives.
class _Week extends StatelessWidget {
  const _Week({required this.lit, required this.today});
  final int lit;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final narrow = DateFormat('EEEEE', locale);
    final full = DateFormat('EEEE', locale);
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: still ? Duration.zero : const Duration(milliseconds: 1100),
      builder: (context, t, _) => Row(
        children: [
          for (var col = 0; col < _week; col++)
            () {
              final ago = _week - 1 - col;
              final day = DateTime(today.year, today.month, today.day - ago);
              final on = lit >> ago & 1 == 1;
              final name = full.format(day);
              // Each day's own stretch of the whole, left to right.
              final start = col * 0.08;
              final local = ((t - start) / 0.44).clamp(0.0, 1.0);
              return Expanded(
                child: Semantics(
                  label: on ? l.rachaDayLit(name) : l.rachaDayDark(name),
                  excludeSemantics: true,
                  child: _Day(
                    label: narrow.format(day).toUpperCase(),
                    on: on,
                    today: ago == 0,
                    linkLeft: on && col > 0 && lit >> (ago + 1) & 1 == 1,
                    t: Curves.easeOutBack.transform(local),
                  ),
                ),
              );
            }(),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.label,
    required this.on,
    required this.today,
    required this.linkLeft,
    required this.t,
  });

  final String label;
  final bool on, today, linkLeft;

  /// How far it has arrived, 0 to 1 (a little past, as it settles).
  final double t;

  static const _dot = 28.0;

  @override
  Widget build(BuildContext context) {
    final appear = t.clamp(0.0, 1.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppFonts.ui(
            size: AppFontSize.caption,
            weight: today ? FontWeight.w700 : FontWeight.w500,
            color: today ? SunnyColors.sol : AppColors.lunaFaint,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: _dot,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Two days in a row hold hands.
              if (linkLeft)
                Positioned(
                  left: -_dot,
                  right: _dot / 2,
                  child: Opacity(
                    opacity: appear,
                    child: Container(
                      height: 2,
                      color: SunnyColors.sol.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              if (on)
                Opacity(
                  opacity: appear,
                  child: Transform.scale(
                    scale: 0.4 + 0.6 * t,
                    child: Container(
                      width: _dot,
                      height: _dot,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [SunnyColors.sol, SunnyColors.solDeep],
                        ),
                      ),
                      child: const Icon(
                        Icons.wb_sunny_rounded,
                        size: 15,
                        color: SunnyColors.ocaso,
                      ),
                    ),
                  ),
                )
              else
                Container(
                  width: _dot,
                  height: _dot,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: today ? 1.5 : 1,
                      color: today
                          ? SunnyColors.sol.withValues(alpha: 0.7)
                          : AppColors.luna.withValues(alpha: 0.12),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The latest movies, to the card's own edges and fading there: the row
/// reads as one that goes on, not as a poster cut short.
class _Recent extends StatelessWidget {
  const _Recent({required this.movies});
  final List<Movie> movies;

  static const _height = 120.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _height,
    child: LayoutBuilder(
      builder: (context, c) => OverflowBox(
        maxWidth: c.maxWidth + AppSpacing.xl * 2,
        minWidth: c.maxWidth + AppSpacing.xl * 2,
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (r) => const LinearGradient(
            colors: [
              Color(0x00000000),
              Color(0xFF000000),
              Color(0xFF000000),
              Color(0x00000000),
            ],
            stops: [0, 0.07, 0.9, 1],
          ).createShader(r),
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            scrollDirection: Axis.horizontal,
            itemCount: movies.length.clamp(0, 10),
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, i) {
              final m = movies[i];
              return Semantics(
                button: true,
                label: m.title,
                excludeSemantics: true,
                child: Pressable(
                  radius: AppRadius.chip,
                  onTap: () =>
                      context.push('/pelicula/${Uri.encodeComponent(m.id)}'),
                  child: MoviePoster(
                    url: MovieResult.image(m.poster, 'w185'),
                    title: m.title,
                    width: 80,
                    opacity: m.status == MovieStatus.abandonada ? 0.45 : 1,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}
