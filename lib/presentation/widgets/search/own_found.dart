import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/sunny/movie.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../screens/sunny/movies/movie_visuals.dart';
import '../../state/library_providers.dart';
import '../../state/live_watch.dart';
import '../../state/movie_providers.dart';
import '../../state/own_first_providers.dart';
import '../../state/search_history_providers.dart';
import '../../state/search_providers.dart';
import '../game/game_visuals.dart';
import 'found_row.dart';
import 'refine.dart' show UnfoldingRow;

const _cover = 36.0;

/// What's already theirs of what they're typing, over Buscar's results: at
/// each letter, before anything comes from the network.
class OwnFound extends ConsumerWidget {
  const OwnFound(this.ambiente, {super.key});

  final Ambiente ambiente;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final (ids, chips) = switch (ambiente) {
      Ambiente.tsuki => _worlds(context, ref),
      Ambiente.sunny => _movies(context, ref),
    };
    return UnfoldingRow(
      child: chips.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: FoundRow(
                title: l.searchOwn,
                from: ids.first,
                children: chips,
              ),
            ),
    );
  }

  (List<String>, List<Widget>) _worlds(BuildContext context, WidgetRef ref) {
    final ids = ref.watchLive(ownWorldsFoundProvider);
    if (ids.isEmpty) return (ids, const []);
    final l = context.l;
    final byId = {
      for (final g in ref.watchLive(gamesProvider).value ?? const <Game>[])
        g.id: g,
    };
    return (
      ids,
      [
        // Taken out meanwhile: no longer there.
        for (final g in ids.map((id) => byId[id]).nonNulls)
          FoundChip(
            key: ValueKey(g.id),
            radius: 14,
            leading: GameCover(game: g, width: _cover),
            name: g.title,
            line: l.status(g.status),
            icon: g.status.icon,
            color: g.status.color,
            semantics: '${g.title}, ${l.status(g.status)}',
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              rememberGameSearch(ref, ref.read(searchTextProvider));
              if (g.igdbId case final igdb?) {
                rememberSeen(
                  ref,
                  ambiente,
                  SeenTitle(id: '$igdb', title: g.title, image: g.coverUrl),
                );
              }
              context.push('/juego/${g.id}');
            },
          ),
      ],
    );
  }

  (List<String>, List<Widget>) _movies(BuildContext context, WidgetRef ref) {
    final ids = ref.watchLive(ownMoviesFoundProvider);
    if (ids.isEmpty) return (ids, const []);
    final l = context.l;
    final byId = {
      for (final m in ref.watchLive(moviesProvider).value ?? const <Movie>[])
        m.id: m,
    };
    return (
      ids,
      [
        for (final m in ids.map((id) => byId[id]).nonNulls)
          FoundChip(
            key: ValueKey(m.id),
            radius: 14,
            // No flight: its poster may be in the grid too.
            leading: MoviePoster(
              url: MovieResult.image(m.poster, 'w185'),
              title: m.title,
              width: _cover,
              named: false,
            ),
            name: m.title,
            line: m.status.label(l, series: m.isSeries),
            icon: m.status.icon,
            color: m.status.color,
            semantics: '${m.title}, ${m.status.label(l, series: m.isSeries)}',
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              rememberMovieSearch(ref, ref.read(movieSearchTextProvider));
              rememberSeen(
                ref,
                ambiente,
                SeenTitle(
                  id: m.id,
                  title: m.title,
                  image: MovieResult.image(m.poster, 'w185'),
                  year: m.year,
                  series: m.isSeries,
                ),
              );
              context.push('/pelicula/${Uri.encodeComponent(m.id)}');
            },
          ),
      ],
    );
  }
}
