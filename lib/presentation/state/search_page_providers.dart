import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/game_search_service.dart';
import '../../domain/ambiente/ambiente.dart';
import '../../domain/catalog/catalog.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_filters.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/sunny/movie_result.dart';
import 'keep_a_while.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'search_providers.dart';

/// [all], the ones [kept] repeats the most first; the rest as they were.
List<String> theirsFirst(List<String> all, Iterable<String> kept) {
  final count = <String, int>{};
  for (final g in kept) {
    count[g] = (count[g] ?? 0) + 1;
  }
  final at = {for (final (i, g) in all.indexed) g: i};
  return [...all]..sort((a, b) {
    final by = (count[b] ?? 0).compareTo(count[a] ?? 0);
    return by != 0 ? by : at[a]!.compareTo(at[b]!);
  });
}

/// Tsuki's genres as Buscar's filters offer them, the Controller's own first.
final gameFilterGenresProvider = Provider<List<String>>(
  // By name, so a world changing builds nothing again.
  (ref) => ref.watch(_gameGenresProvider).split('|'),
);

final _gameGenresProvider = Provider<String>(
  (ref) => theirsFirst(Catalog.genres, [
    for (final g in ref.watch(gamesProvider).value ?? const <Game>[])
      ...g.genres,
  ]).join('|'),
);

/// The same in Sunny, only the ones the kind picked has.
final movieFilterGenresProvider = Provider<List<String>>((ref) {
  final series = ref.watch(movieSearchKindProvider) == SearchKind.series;
  return [
    for (final g in ref.watch(_movieGenresProvider).split('|'))
      if (!series || MovieGenres.series.contains(g)) g,
  ];
});

final _movieGenresProvider = Provider<String>(
  (ref) => theirsFirst(MovieGenres.explore, [
    for (final m in ref.watch(moviesProvider).value ?? const <Movie>[])
      ...m.genres,
  ]).join('|'),
);

/// The genres Sunny's library has (or is filtered by), the ones it has the
/// most first.
final movieLibraryGenresProvider = Provider.autoDispose<List<String>>((ref) {
  final kept = [
    for (final m in ref.watch(moviesProvider).value ?? const <Movie>[])
      ...m.genres,
  ];
  final here = {
    ...kept,
    ...ref.watch(movieQueryProvider.select((q) => q.genres)),
  };
  return [
    for (final g in theirsFirst(MovieGenres.all, kept))
      if (here.contains(g)) g,
  ];
});

/// About how many worlds there are with some filters and no words; null
/// when nobody can tell. Asked a moment after they're picked: several taps,
/// one question.
final gameCountProvider = FutureProvider.autoDispose.family<int?, GameFilters>((
  ref,
  filters,
) async {
  final service = switch (ref.watch(gameSearchServiceProvider)) {
    final GameCounter c => c,
    _ => null,
  };
  if (service == null) return null;
  await Future<void>.delayed(const Duration(milliseconds: 350));
  if (!ref.mounted) return null;
  keepAWhile(ref);
  return service.count(filters);
}, retry: noRetry);

/// Buscar was opened to see this week's (or this year's) whole list: that
/// world's screen goes to it, and takes this back.
class ShowListNotifier extends Notifier<Ambiente?> {
  @override
  Ambiente? build() => null;
  void ask(Ambiente world) => state = world;
  void done() => state = null;
}

final showSearchListProvider = NotifierProvider<ShowListNotifier, Ambiente?>(
  ShowListNotifier.new,
);

/// Everything asked in Tsuki's Buscar taken off: its first screen again.
/// False if there was nothing to take.
bool leaveGameSearch(WidgetRef ref) {
  if (ref.read(searchTextProvider).isEmpty &&
      ref.read(gameFiltersProvider).isEmpty) {
    return false;
  }
  ref.read(searchTextProvider.notifier).lookFor('');
  return true;
}

/// The same in Sunny's; the kind stays.
bool leaveMovieSearch(WidgetRef ref) {
  if (ref.read(movieSearchTextProvider).isEmpty &&
      ref.read(movieFiltersProvider).isEmpty &&
      ref.read(moviePickedGenreProvider) == null) {
    return false;
  }
  ref.read(movieSearchTextProvider.notifier).setNow('');
  ref.read(movieFiltersProvider.notifier).clear();
  ref.read(movieExploreGenreProvider.notifier).set(null);
  return true;
}
