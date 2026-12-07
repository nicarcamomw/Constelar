import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/movie_providers.dart';
import '../../../widgets/glass/glass_controls.dart';
import '../../../widgets/loading_block.dart';
import 'movie_grid.dart' show MakersLine;
import 'movie_visuals.dart';

/// A movie found in TMDB: its poster and summary, and two buttons to bring
/// it home (to watch, or seen).
Future<void> showMovieSheet(BuildContext context, MovieResult result) {
  HapticFeedback.selectionClick();
  return showGlassSheet(context, builder: (_) => MovieSheet(result: result));
}

class MovieSheet extends ConsumerWidget {
  const MovieSheet({super.key, required this.result});
  final MovieResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final owned = ref.watch(ownedMovieProvider)(result);
    // The details (director, runtime, IMDb) arrive a moment later.
    final fetched = ref.watch(movieDetailsProvider(result.ref));
    final details = fetched.value;
    final r = details ?? result;
    final coming = details == null && fetched.isLoading;
    final series = r.isSeries;
    final meta = [
      if (series) l.movieSeriesBadge,
      if (r.year != null) '${r.year}',
      if (series && r.seasons != null) l.movieSeasons(r.seasons!),
      if (series && r.episodes != null) l.movieEpisodes(r.episodes!),
      if (r.runtime != null)
        series
            ? l.movieEpisodeRuntime(r.runtime!)
            : formatRuntime(l, r.runtime!),
    ].join(' · ');

    Future<void> add(MovieStatus status) async {
      HapticFeedback.mediumImpact();
      final m = await ref.read(movieActionsProvider).add(r, status);
      if (!context.mounted) return;
      // Taken now: once the sheet closes its context is gone.
      final router = GoRouter.of(context);
      Navigator.pop(context);
      showSunnySnack(
        context,
        l.movieStoring,
        detail: m.title,
        action: l.movieOpen,
        actionIcon: Icons.arrow_forward_rounded,
        onAction: () => router.push('/pelicula/${Uri.encodeComponent(m.id)}'),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MoviePoster(url: r.posterUrl, title: r.title, width: 104),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.title,
                      style: AppFonts.display(size: AppFontSize.headline),
                    ),
                    if (r.originalTitle != null)
                      Text(
                        r.originalTitle!,
                        style: AppFonts.ui(color: AppColors.lunaFaint),
                      ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(meta, style: AppFonts.ui(color: AppColors.lunaDim)),
                    ],
                    if (coming) ...[
                      const SizedBox(height: AppSpacing.sm),
                      const LoadingBlock(width: 150, height: 13),
                    ] else if (r.directors.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      MakersLine(
                        series: series,
                        names: r.directors,
                        makers: r.makers,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (r.imdbRating != null)
                          ImdbBadge(rating: r.imdbRating!),
                        if (r.rating != null)
                          Text(
                            'TMDB ${r.rating}%',
                            style: AppFonts.ui(
                              size: AppFontSize.body,
                              color: AppColors.lunaFaint,
                              weight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (r.genres.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              r.genres.map((g) => movieGenreName(l, g)).join(' · '),
              style: AppFonts.label(color: SunnyColors.sol),
            ),
          ],
          if (r.summary == null && coming) ...[
            const SizedBox(height: AppSpacing.md),
            const TextSkeleton(lines: 3),
          ],
          if (r.summary != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              r.summary!,
              style: AppFonts.ui(
                size: AppFontSize.bodyLg,
                color: AppColors.lunaDim,
                height: 1.45,
              ),
            ),
          ],
          if (r.watch case final watch? when !watch.isEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            WatchSection(watch: watch, compact: true),
          ],
          const SizedBox(height: AppSpacing.xl),
          if (owned != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                MovieStatusDot(status: owned.status),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '${l.movieInLibrary} · ${owned.status.label(l, series: series)}',
                  style: AppFonts.ui(color: owned.status.color),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SunButton(
              label: l.movieOpen,
              icon: Icons.arrow_forward_rounded,
              onPressed: () {
                Navigator.pop(context);
                context.push('/pelicula/${Uri.encodeComponent(owned.id)}');
              },
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: SunButton(
                    label: l.movieStatusPorVer,
                    icon: Icons.bookmark_add_rounded,
                    color: SunnyColors.alba,
                    filled: false,
                    onPressed: () => add(MovieStatus.porVer),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: series
                      ? SunButton(
                          label: l.movieStatusViendo,
                          icon: Icons.play_circle_rounded,
                          onPressed: () => add(MovieStatus.viendo),
                        )
                      : SunButton(
                          label: l.movieMarkSeen,
                          icon: Icons.wb_sunny_rounded,
                          onPressed: () => add(MovieStatus.vista),
                        ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A movie TMDB doesn't have, by hand.
Future<void> showAddMovieSheet(BuildContext context, {String? title}) =>
    showGlassSheet(context, builder: (_) => AddMovieSheet(title: title));

class AddMovieSheet extends ConsumerStatefulWidget {
  const AddMovieSheet({super.key, this.title});
  final String? title;

  @override
  ConsumerState<AddMovieSheet> createState() => _AddMovieSheetState();
}

class _AddMovieSheetState extends ConsumerState<AddMovieSheet> {
  late final _title = TextEditingController(text: widget.title);
  final _year = TextEditingController();
  final _runtime = TextEditingController();
  final _director = TextEditingController();
  final _episodes = TextEditingController();
  var _status = MovieStatus.vista;
  var _series = false;

  @override
  void dispose() {
    _title.dispose();
    _year.dispose();
    _runtime.dispose();
    _director.dispose();
    _episodes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final l = context.l;
    final m = await ref
        .read(movieActionsProvider)
        .addByHand(
          title: title,
          year: int.tryParse(_year.text.trim()),
          runtime: int.tryParse(_runtime.text.trim()),
          director: _director.text,
          status: _status,
          series: _series,
          episodes: int.tryParse(_episodes.text.trim()),
        );
    if (!mounted) return;
    Navigator.pop(context);
    showSunnySnack(context, l.movieStoring, detail: m.title);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.movieAddTitle,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: AppSpacing.lg),
          GlassTextField(
            controller: _title,
            hint: l.movieFieldTitle,
            icon: Icons.movie_rounded,
            autofocus: widget.title == null,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: GlassTextField(
                  controller: _year,
                  hint: l.movieFieldYear,
                  icon: Icons.event_rounded,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: GlassTextField(
                  controller: _runtime,
                  hint: l.movieFieldRuntime,
                  icon: Icons.timer_rounded,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GlassChip(
            label: l.movieAddIsSeries,
            icon: Icons.live_tv_rounded,
            color: SunnyColors.alba,
            selected: _series,
            onTap: () => setState(() {
              _series = !_series;
              // "Seen" and "watching" belong to one kind each.
              if (!_series && _status == MovieStatus.viendo) {
                _status = MovieStatus.vista;
              }
            }),
          ),
          if (_series) ...[
            const SizedBox(height: AppSpacing.md),
            GlassTextField(
              controller: _episodes,
              hint: l.movieFieldEpisodes,
              icon: Icons.format_list_numbered_rounded,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          GlassTextField(
            controller: _director,
            hint: l.movieFieldDirector,
            icon: Icons.videocam_rounded,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final s
                  in _series ? MovieStatus.forSeries : MovieStatus.forMovies)
                GlassChip(
                  label: s.label(l, series: _series),
                  icon: s.icon,
                  color: s.color,
                  selected: s == _status,
                  onTap: () => setState(() => _status = s),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          ListenableBuilder(
            listenable: _title,
            builder: (context, _) => SunButton(
              label: l.movieAdd,
              icon: Icons.add_rounded,
              onPressed: _title.text.trim().isEmpty ? null : _save,
            ),
          ),
        ],
      ),
    );
  }
}
