import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/game_search_service.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/logic/library_query.dart';
import 'keep_a_while.dart';
import 'library_providers.dart';
import 'search_providers.dart' show gameSearchServiceProvider, noRetry;

/// The rest of a world's saga, oldest first; null when it's alone in it
/// (or the search can't tell).
final gameSagaProvider = FutureProvider.autoDispose.family<GameSaga?, int>((
  ref,
  igdbId,
) {
  keepAWhile(ref);
  return switch (ref.watch(gameSearchServiceProvider)) {
    final GameWorlds igdb => igdb.saga(igdbId),
    _ => Future.value(),
  };
}, retry: noRetry);

/// A studio and the worlds it made.
final gameStudioProvider = FutureProvider.autoDispose.family<GameStudio?, int>((
  ref,
  companyId,
) {
  keepAWhile(ref);
  return switch (ref.watch(gameSearchServiceProvider)) {
    final GameWorlds igdb => igdb.studio(companyId),
    _ => Future.value(),
  };
}, retry: noRetry);

/// The IGDB ids of the worlds whose time ahead is shown: being played and
/// waiting. A string, so a change elsewhere in the library asks nothing.
final _timedIdsProvider = Provider<String>((ref) {
  final ids = ref.watch(
    gamesProvider.select(
      (v) => [
        for (final g in v.value ?? const <Game>[])
          if (g.igdbId != null &&
              (g.status == GameStatus.jugando ||
                  g.status == GameStatus.pendiente))
            g.igdbId!,
      ]..sort(),
    ),
  );
  return ids.join(',');
});

/// How long the worlds being played and waiting take, by IGDB id: one
/// question for all of them.
final libraryTimesProvider = FutureProvider<Map<int, TimeToBeat>>((ref) async {
  final key = ref.watch(_timedIdsProvider);
  if (ref.watch(gameSearchServiceProvider) case final GameWorlds igdb
      when key.isNotEmpty) {
    return igdb.timesToBeat([for (final s in key.split(',')) int.parse(s)]);
  }
  return const {};
}, retry: noRetry);

/// The times the library is ordered by: only asked when it's ordered by
/// what's shortest.
final sortTimesProvider = Provider<Map<int, TimeToBeat>>((ref) {
  final by = ref.watch(libraryQueryProvider.select((q) => q.sort));
  if (by != LibrarySort.corto) return const {};
  return ref.watch(libraryTimesProvider).value ?? const {};
});
