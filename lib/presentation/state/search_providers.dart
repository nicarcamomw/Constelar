import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/game_search_service.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/logic/library_query.dart' show normalize;
import 'library_providers.dart';

/// Set at build time: --dart-define=IGDB_PROXY_URL=https://.../igdb
const igdbProxyUrl = String.fromEnvironment('IGDB_PROXY_URL');

final gameSearchServiceProvider = Provider<GameSearchService>((ref) {
  if (igdbProxyUrl.isNotEmpty) return HttpGameSearch(igdbProxyUrl);
  if (kDebugMode || kIsWeb) return DemoGameSearch();
  return const UnconfiguredGameSearch();
});

/// Never retried on its own: Riverpod's automatic retry keeps a failing
/// request "loading" forever. A failure shows, with a button to retry.
Duration? noRetry(int _, Object _) => null;

final trendingProvider = FutureProvider<List<GameResult>>(
  (ref) => ref.watch(gameSearchServiceProvider).trending(),
  retry: noRetry,
);

/// What the search field holds right now.
class SearchTextNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String value) => state = value;
}

final searchTextProvider = NotifierProvider<SearchTextNotifier, String>(
  SearchTextNotifier.new,
);

/// Results for the current text, debounced: typing "hollow" asks once.
/// null when the text is too short to search (the screen shows trending).
final searchResultsProvider = FutureProvider<List<GameResult>?>((ref) async {
  final q = ref.watch(searchTextProvider).trim();
  if (q.length < 2) return null;
  var cancelled = false;
  ref.onDispose(() => cancelled = true);
  await Future<void>.delayed(const Duration(milliseconds: 350));
  if (cancelled) return null;
  return ref.watch(gameSearchServiceProvider).search(q);
}, retry: noRetry);

/// One game's details from IGDB (launch day per platform). Null when IGDB
/// doesn't know it; an error when it can't be reached.
final gameDetailsProvider = FutureProvider.family<GameResult?, int>(
  (ref, igdbId) => ref.watch(gameSearchServiceProvider).game(igdbId),
  retry: noRetry,
);

/// Library games by IGDB id: to mark results already in the library.
final libraryByIgdbProvider = Provider<Map<int, Game>>(
  (ref) => {
    for (final g in ref.watch(gamesProvider).value ?? const <Game>[])
      if (g.igdbId != null) g.igdbId!: g,
  },
);

/// The library world an IGDB result is, if any: by IGDB id, or by title for
/// worlds added by hand.
final ownedWorldProvider = Provider<Game? Function(GameResult)>((ref) {
  final games = ref.watch(gamesProvider).value ?? const <Game>[];
  final byIgdb = {
    for (final g in games)
      if (g.igdbId != null) g.igdbId!: g,
  };
  final byTitle = {
    for (final g in games)
      if (g.igdbId == null) normalize(g.title): g,
  };
  return (r) => byIgdb[r.id] ?? byTitle[normalize(r.name)];
});
