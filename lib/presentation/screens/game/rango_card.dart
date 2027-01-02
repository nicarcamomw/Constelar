import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/rango.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/game/rango_sky.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/unfold.dart';
import 'camino_card.dart';
import 'camino_sheets.dart' show CaminoButton;
import 'rango_sheets.dart';

/// How a world can be told: by its rank or its seasons, by its stops, or
/// (a fighting game with a story) either.
typedef Standing = ({RangoKind? rango, bool camino, bool endless});

/// What [game] can be told by, with what's known of it so far.
Standing standingOf(WidgetRef ref, Game game) {
  RangoKind? kind({List<String> modes = const []}) =>
      rangoKindOf(igdbId: game.igdbId, genres: game.genres, modes: modes);
  final (known, by) = switch (game.igdbId) {
    final id? when kind() == null => ref.watch(
      gameDetailsProvider(id).select(
        (d) => (d.hasValue || d.hasError, kind(modes: d.value?.modes ?? [])),
      ),
    ),
    _ => (true, kind()),
  };
  // A game of its own ways is walked, whatever else it is.
  final walked = switch (game.igdbId) {
    final id? when by != null => ref.watch(
      gameGuideProvider(id).select((g) => g.value?.ways.isNotEmpty ?? false),
    ),
    _ => false,
  };
  return (
    // One who'd rather tell it by stops isn't asked for its rank too.
    rango: game.rango?.kind ?? (game.camino == null || walked ? by : null),
    // While it isn't known, nothing's asked that may be taken back.
    camino:
        game.camino != null ||
        walked ||
        game.rango == null && known && by == null,
    endless:
        !walked && game.camino == null && (game.rango != null || by != null),
  );
}

/// Where the Controller is in [game]: how it's going, if it has no end, and
/// its stops, if it has one.
class StandingSection extends ConsumerWidget {
  const StandingSection({super.key, required this.game, required this.kept});
  final Game game;
  final bool kept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = kept && game.status == GameStatus.jugando;
    final told = kept && (game.rango != null || game.camino != null);
    final by = playing || told ? standingOf(ref, game) : null;
    final rango = kept && (game.rango != null || playing && by?.rango != null);
    final camino =
        kept && (game.camino != null || playing && (by?.camino ?? false));
    Widget part(bool open, Widget Function() card) => Unfold(
      open: open,
      child: open
          ? Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: card(),
            )
          : null,
    );
    return Column(
      children: [
        part(rango, () => RangoCard(game: game, kind: by!.rango!)),
        part(camino, () => CaminoCard(game: game)),
      ],
    );
  }
}

/// Whether what's won in [game] are races.
bool racesIn(Game game) =>
    game.genres.contains('Carreras') && !game.genres.contains('Deportes');

/// How it's going in a world with no end, on its ficha: its constellation,
/// its rank (or its place this season) and what there is to practice. With
/// nothing yet, the way to write it down.
class RangoCard extends ConsumerWidget {
  const RangoCard({super.key, required this.game, required this.kind});
  final Game game;

  /// By what it'd be told, if it isn't yet.
  final RangoKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final color = CoverTone.of(context, AppColors.seron);
    final rango = game.rango;
    final actions = ref.read(libraryActionsProvider);
    final clock = ref.read(clockProvider);
    final seasons = (rango?.kind ?? kind) == RangoKind.temporada;
    void tell() => unawaited(tellRango(context, actions, game, kind, clock));
    if (rango == null) {
      return GlassCard(
        onTap: tell,
        child: Row(
          children: [
            Icon(
              seasons
                  ? Icons.emoji_events_rounded
                  : Icons.military_tech_rounded,
              color: color,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    seasons ? l.rangoSeasonsTitle : l.rangoTitle,
                    style: AppFonts.ui(weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    seasons ? l.rangoInviteSeasons : l.rangoInvite,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
          ],
        ),
      );
    }
    final here = rango.here;
    final under = rangoUnder(l, game, rango, ref.watch(todayProvider));
    return GlassCard(
      tint: color,
      glow: 0.35,
      onTap: () => GoRouter.maybeOf(context)?.push(rangoRoute(game)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (seasons ? l.rangoSeasonsTitle : l.rangoTitle).toUpperCase(),
                  style: AppFonts.label(color: color),
                ),
              ),
              Text(
                seasons
                    ? l.rangoSeasons(rango.seasons)
                    : l.rangoSeason(here.season),
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  weight: FontWeight.w600,
                  color: AppColors.lunaDim,
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.lunaFaint,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          RangoSky(rango: rango, color: color),
          const SizedBox(height: AppSpacing.sm),
          Text(l.caminoHere, style: AppFonts.ui(color: AppColors.lunaDim)),
          AnimatedSize(
            duration: AppMotion.normal,
            curve: AppMotion.move,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.markName(rango, here),
                    style: AppFonts.display(size: AppFontSize.headline),
                  ),
                  if (under.isNotEmpty)
                    Text(under, style: AppFonts.ui(color: AppColors.lunaDim)),
                  if (here.note case final note?) ...[
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.edit_note_rounded,
                            size: 16,
                            color: AppColors.lunaFaint,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            note,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.ui(color: AppColors.lunaDim),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Unfold(
            open: game.status == GameStatus.jugando,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: CaminoButton(
                      label: seasons ? l.rangoTell : l.rangoChanged,
                      icon: Icons.auto_awesome_rounded,
                      color: color,
                      onTap: tell,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: CaminoButton(
                      label: l.rangoNote,
                      icon: Icons.edit_rounded,
                      color: color,
                      filled: false,
                      onTap: () => unawaited(noteRango(context, actions, game)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What goes under where they are: the season's matches, or the best rank
/// reached and when.
String rangoUnder(AppLocalizations l, Game game, Rango rango, DateTime today) {
  if (rango.kind == RangoKind.temporada) {
    return l.markCount(rango.here, races: racesIn(game));
  }
  if (rango.marks.length < 2) return '';
  final best = rango.marks[rango.best];
  return rango.height(best) > rango.height(rango.here)
      ? l.rangoBest(
          l.markName(rango, best),
          formatWholeDay(best.at, now: today),
        )
      : l.rangoBestNow;
}
