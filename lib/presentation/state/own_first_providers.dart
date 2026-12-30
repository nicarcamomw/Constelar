import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/catalog/platform_family.dart';
import '../../domain/entities/game.dart';
import '../../domain/logic/own_first.dart';
import '../../domain/sunny/movie.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'search_providers.dart';

/// At most this many of theirs over Buscar's results.
const _most = 8;

/// The worlds in the library that Buscar's field names, by id: found on the
/// phone at each letter, before any answer comes (or with no signal).
///
/// What's kept or taken out meanwhile doesn't change it, only the words do:
/// a result kept from the grid doesn't push the grid down under the finger.
/// Only those of the console picked, if one is. None with other filters on,
/// or while Buscar leaves out what's theirs.
final ownWorldsFoundProvider = Provider<List<String>>((ref) {
  final typed = ref.watch(searchTextProvider);
  if (typed.trim().length < 2 ||
      ref.watch(gameSearchHideOwnedProvider) ||
      ref.watch(
        gameFiltersProvider.select(
          (f) => !f.copyWith(families: const {}).isEmpty,
        ),
      )) {
    return const [];
  }
  // Not come yet: found once it does.
  if (!ref.watch(gamesProvider.select((g) => g.hasValue))) return const [];
  final on = ref.watch(gameFiltersProvider.select((f) => f.families));
  final games = [
    for (final g in ref.read(gamesProvider).value!)
      if (_isOn(g.platform, on)) g,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return [
    for (final g in namedBy<Game>(
      typed,
      games,
      names: (g) => [g.title],
    ).take(_most))
      g.id,
  ];
});

/// Whether a world of [platform] is on any of [families] (none: anywhere).
/// One with no console said may be.
bool _isOn(String? platform, Set<PlatformFamily> families) {
  if (families.isEmpty || platform == null) return true;
  final f = PlatformFamily.of(platform);
  return f == null ||
      families.contains(f == PlatformFamily.steamDeck ? PlatformFamily.pc : f);
}

/// The same in Sunny, of the kind picked; by who made them, too.
final ownMoviesFoundProvider = Provider<List<String>>((ref) {
  final typed = ref.watch(movieSearchTextProvider);
  final kind = ref.watch(movieSearchKindProvider);
  if (typed.trim().length < 2 ||
      kind == SearchKind.people ||
      ref.watch(searchHideOwnedProvider) ||
      ref.watch(movieFiltersProvider.select((f) => !f.isEmpty)) ||
      ref.watch(moviePickedGenreProvider) != null) {
    return const [];
  }
  if (!ref.watch(moviesProvider.select((m) => m.hasValue))) return const [];
  final series = kind.onlySeries;
  final movies = [
    for (final m in ref.read(moviesProvider).value!)
      if (series == null || m.isSeries == series) m,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return [
    for (final m in namedBy<Movie>(
      typed,
      movies,
      names: (m) => [m.title, ?m.originalTitle],
      makers: (m) => m.directors,
    ).take(_most))
      m.id,
  ];
});
