import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/movie_providers.dart';
import '../../../widgets/glass/glass_controls.dart';
import 'movie_detail_screen.dart' show MovieBackdrop;
import 'movie_grid.dart';
import '../../../widgets/loading_block.dart';
import 'movie_visuals.dart';

/// Someone's movies and series: Nolan's, Zendaya's. Their photo, what they
/// do, and their titles, the most seen first.
class PersonScreen extends ConsumerStatefulWidget {
  const PersonScreen({super.key, required this.id, this.initial});

  final int id;

  /// What the list already knew of them: shown while the rest comes.
  final PersonResult? initial;

  @override
  ConsumerState<PersonScreen> createState() => _PersonScreenState();
}

class _PersonScreenState extends ConsumerState<PersonScreen> {
  /// Movies (false), series (true), or both.
  bool? _series;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final async = ref.watch(personWorksProvider(widget.id));
    final person = async.value?.person ?? widget.initial;
    final works = async.value?.works;
    final top = MediaQuery.paddingOf(context).top;
    final hasMovies = works?.any((w) => !w.isSeries) ?? false;
    final hasSeries = works?.any((w) => w.isSeries) ?? false;
    final shown = works
        ?.where((w) => _series == null || w.isSeries == _series)
        .toList();

    final Paged<MovieResult> paged = switch (async) {
      AsyncData() => Paged(items: shown ?? const [], page: 1),
      AsyncError(:final error) => Paged(error: error),
      _ => const Paged(loading: true),
    };

    return Scaffold(
      backgroundColor: SunnyColors.ocaso,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Behind them: a still of their best-known title.
          MovieBackdrop(
            url: works
                ?.where((w) => w.backdrop != null)
                .firstOrNull
                ?.backdropUrl,
          ),
          if (async.hasValue && async.value == null)
            // As the searches say they found nothing: not a lone line.
            Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.page),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.person_off_rounded,
                      size: 40,
                      color: AppColors.lunaFaint,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l.personGone,
                      textAlign: TextAlign.center,
                      style: AppFonts.ui(
                        size: AppFontSize.title,
                        color: AppColors.lunaDim,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    top + 64,
                    AppSpacing.page,
                    AppSpacing.lg,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _Header(
                      id: widget.id,
                      person: person,
                      count: works?.length,
                    ),
                  ),
                ),
                if (hasMovies && hasSeries)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      0,
                      AppSpacing.page,
                      AppSpacing.lg,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Wrap(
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
                              selected: _series == k,
                              onTap: () => setState(() => _series = k),
                            ),
                        ],
                      ),
                    ),
                  ),
                PagedGrid<MovieResult>(
                  paged: paged,
                  label: SectionLabel(l.personWorks),
                  keyOf: (r) => '${r.isSeries}:${r.id}',
                  tile: (context, r) => MovieTile(result: r),
                  onMore: () {},
                  onRetry: () => ref.invalidate(personWorksProvider(widget.id)),
                  error: (_) => Column(
                    children: [
                      Text(
                        l.movieSearchUnreachable,
                        textAlign: TextAlign.center,
                        style: AppFonts.ui(color: AppColors.lunaDim),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(personWorksProvider(widget.id)),
                        child: Text(
                          l.retry,
                          style: AppFonts.ui(
                            color: SunnyColors.sol,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  noMatch: Text(
                    l.personNoWorks,
                    textAlign: TextAlign.center,
                    style: AppFonts.ui(color: AppColors.lunaDim),
                  ),
                ),
              ],
            ),
          const TopScrim(color: SunnyColors.ocaso),
          Positioned(
            top: top + AppSpacing.sm,
            left: AppSpacing.page,
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: l.back,
              onTap: () => Navigator.maybePop(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.id, required this.person, this.count});

  final int id;
  final PersonResult? person;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final p = person;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Hero(
          tag: 'persona-$id',
          child: MoviePoster(
            url: MovieResult.image(p?.photo),
            title: p?.name ?? '',
            width: 112,
            glow: 0.22,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (p == null)
                const LoadingBlock(width: 180, height: 26)
              else
                Text(
                  p.name,
                  style: AppFonts.display(size: AppFontSize.headline),
                ),
              const SizedBox(height: AppSpacing.xs),
              if (p?.department != null)
                Text(
                  personDepartment(l, p!.department),
                  style: AppFonts.ui(color: SunnyColors.sol),
                ),
              if (count != null)
                Text(
                  l.personWorksCount(count!),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
