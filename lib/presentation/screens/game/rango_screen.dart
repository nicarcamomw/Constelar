import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/rango.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/game/camino_sky.dart' show paintCaminoStar;
import '../../widgets/game/rango_sky.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sky/starfield.dart';
import 'rango_card.dart';
import 'rango_sheets.dart';

/// All a world's ranks, or its seasons: its constellation, and each star
/// with its day and its note, the last one first.
class RangoScreen extends ConsumerWidget {
  const RangoScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final kept = ref.watch(gameProvider(id));
    final game = kept.value;
    if (game == null && kept.hasValue) return const GonePage();
    final kind =
        game?.rango?.kind ??
        (game == null ? null : standingOf(ref, game).rango) ??
        RangoKind.rango;
    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: CoverTone(
        url: game?.coverUrl,
        ground: AppColors.vacio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Starfield(seed: 11),
            if (game != null) _All(game: game, kind: kind),
            const TopScrim(firm: true),
            ScreenTopBar(
              title: kind == RangoKind.temporada
                  ? l.rangoSeasonsTitle
                  : l.rangoTitle,
            ),
          ],
        ),
      ),
    );
  }
}

class _All extends ConsumerWidget {
  const _All({required this.game, required this.kind});
  final Game game;
  final RangoKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final rango = game.rango;
    final color = CoverTone.of(context, AppColors.seron);
    final actions = ref.read(libraryActionsProvider);
    final padding = MediaQuery.paddingOf(context);
    // A season heads its ranks; its own star says it already.
    final rows = <({int? season, int? mark})>[];
    if (rango != null) {
      for (var i = rango.marks.length - 1; i >= 0; i--) {
        final season = rango.marks[i].season;
        if (rango.kind == RangoKind.rango &&
            (i == rango.marks.length - 1 ||
                rango.marks[i + 1].season != season)) {
          rows.add((season: season, mark: null));
        }
        rows.add((season: null, mark: i));
      }
    }
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            padding.top + 72,
            AppSpacing.page,
            AppSpacing.xl,
          ),
          sliver: SliverList.list(
            children: [
              Text(
                game.title,
                style: AppFonts.ui(
                  size: AppFontSize.title,
                  color: AppColors.lunaDim,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (rango == null)
                RangoCard(game: game, kind: kind)
              else
                _Summary(game: game, rango: rango, color: color),
            ],
          ),
        ),
        if (rango != null) ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            sliver: SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (context, i) => switch (rows[i]) {
                (:final season?, mark: _) => Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.sm,
                    bottom: AppSpacing.md,
                  ),
                  child: Text(
                    l.rangoSeason(season).toUpperCase(),
                    style: AppFonts.label(color: color),
                  ),
                ),
                (season: _, :final mark) => _Star(
                  game: game,
                  rango: rango,
                  index: mark!,
                  color: color,
                  joined: i < rows.length - 1 && rows[i + 1].mark != null,
                  onTap: () => unawaited(
                    editMarca(
                      context,
                      actions,
                      game,
                      mark,
                      ref.read(clockProvider),
                    ),
                  ),
                ),
              },
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              padding.bottom + AppSpacing.xxl,
            ),
            sliver: SliverList.list(
              children: [
                if (rango.kind == RangoKind.rango)
                  GlassCard(
                    onTap: () => unawaited(editEscala(context, actions, game)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.rangoLadder,
                            style: AppFonts.ui(weight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        const Icon(
                          Icons.edit_rounded,
                          size: 16,
                          color: AppColors.lunaFaint,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: TextButton(
                    onPressed: () =>
                        unawaited(clearRango(context, actions, game)),
                    child: Text(
                      l.rangoClear,
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// The constellation, and in numbers: the best, the seasons and the hours.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.game,
    required this.rango,
    required this.color,
  });
  final Game game;
  final Rango rango;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final best = rango.marks[rango.best];
    final numbers = [
      (
        rango.kind == RangoKind.temporada
            ? formatPlace(best.place)
            : l.markName(rango, best),
        l.rangoYourBest,
      ),
      if (rango.kind == RangoKind.rango)
        ('${rango.marks.length}', l.rangoStars),
      if (game.hours > 0) (formatHours(game.hours), l.caminoPlayed),
    ];
    return GlassCard(
      tint: color,
      child: Column(
        children: [
          RangoSky(rango: rango, color: color, height: 190, most: 30),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (value, what) in numbers)
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            value,
                            style: AppFonts.display(size: AppFontSize.titleLg),
                          ),
                        ),
                        Text(
                          what,
                          textAlign: TextAlign.center,
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            color: AppColors.lunaDim,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One mark beside its star, joined to the one before it.
class _Star extends ConsumerWidget {
  const _Star({
    required this.game,
    required this.rango,
    required this.index,
    required this.color,
    required this.joined,
    required this.onTap,
  });
  final Game game;
  final Rango rango;
  final int index;
  final Color color;
  final bool joined;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final m = rango.marks[index];
    final here = index == rango.marks.length - 1;
    final seasons = rango.kind == RangoKind.temporada;
    final count = seasons ? l.markCount(m, races: racesIn(game)) : '';
    final dim = AppFonts.ui(
      size: AppFontSize.caption,
      color: AppColors.lunaDim,
    );
    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 44,
          child: CustomPaint(
            painter: _StarPainter(color: color, here: here, joined: joined),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 54, bottom: AppSpacing.lg),
          child: Pressable(
            radius: 12,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 48,
                minWidth: double.infinity,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.markName(rango, m),
                    style: AppFonts.ui(
                      size: here ? AppFontSize.titleLg : AppFontSize.title,
                      weight: here ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  if (count.isNotEmpty) Text(count, style: dim),
                  Text(
                    [
                      if (seasons) l.rangoSeason(m.season),
                      formatDay(m.at, now: ref.watch(todayProvider)),
                      if (index == rango.best && rango.marks.length > 1)
                        l.rangoYourBest,
                    ].join(' · '),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                  if (m.note case final note?) Text(note, style: dim),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter({
    required this.color,
    required this.here,
    required this.joined,
  });
  final Color color;
  final bool here, joined;

  @override
  void paint(Canvas canvas, Size size) {
    final star = Offset(size.width / 2, 12);
    if (joined) {
      final to = Offset(star.dx, size.height);
      canvas
        ..drawLine(
          star,
          to,
          Paint()
            ..strokeWidth = 5
            ..color = color.withValues(alpha: 0.15),
        )
        ..drawLine(
          star,
          to,
          Paint()
            ..strokeWidth = 1.5
            ..color = color,
        );
    }
    paintCaminoStar(canvas, star, here ? 5.4 : 3.4, color);
  }

  @override
  bool shouldRepaint(_StarPainter old) =>
      old.color != color || old.here != here || old.joined != joined;
}
