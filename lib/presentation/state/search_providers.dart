import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/game_search_service.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/logic/library_query.dart' show normalize;
import 'language_providers.dart';
import 'library_providers.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

/// Set at build time: --dart-define=IGDB_PROXY_URL=https://.../igdb
const igdbProxyUrl = String.fromEnvironment('IGDB_PROXY_URL');

final gameSearchServiceProvider = Provider<GameSearchService>((ref) {
  if (igdbProxyUrl.isNotEmpty) {
    // Summaries in the language the app speaks (IGDB writes in English).
    final lang =
        ref.watch(appLanguageProvider).code ??
        PlatformDispatcher.instance.locale.languageCode;
    return HttpGameSearch(igdbProxyUrl, lang: lang);
  }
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

/// What the search field holds right now. Only the field listens to it:
/// the results follow [searchQueryProvider], which changes once the
/// fingers pause, so the grid isn't rebuilt with every letter.
class SearchTextNotifier extends Notifier<String> {
  Timer? _pause;

  @override
  String build() {
    ref.onDispose(() => _pause?.cancel());
    return '';
  }

  /// Typed: searched once the fingers pause ("hollow" asks once).
  void set(String value) {
    state = value;
    _pause?.cancel();
    final q = value.trim();
    final query = ref.read(searchQueryProvider.notifier);
    // Too short to search: back to trending at once.
    if (q.length < 2) return query.set('');
    _pause = Timer(const Duration(milliseconds: 350), () => query.set(q));
  }

  /// Enter: searched now.
  void setNow(String value) {
    _pause?.cancel();
    state = value;
    final q = value.trim();
    ref.read(searchQueryProvider.notifier).set(q.length < 2 ? '' : q);
  }
}

final searchTextProvider = NotifierProvider<SearchTextNotifier, String>(
  SearchTextNotifier.new,
);

/// What's searched: the text once typing pauses ('' shows trending).
class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String q) => state = q;
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

/// Results for what's searched; null while showing trending.
final searchResultsProvider = FutureProvider<List<GameResult>?>((ref) {
  final q = ref.watch(searchQueryProvider);
  if (q.isEmpty) return null;
  return ref.watch(gameSearchServiceProvider).search(q);
}, retry: noRetry);

const _consolesKey = 'search_consoles';

final _consolesRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_consolesKey),
);

/// Covers in Tsuki's Buscar show the consoles a game is on (on unless
/// turned off in Perfil).
final searchConsolesProvider = Provider<bool>(
  (ref) => ref.watch(_consolesRawProvider).value != 'off',
);

Future<void> setSearchConsoles(WidgetRef ref, bool on) =>
    ref.read(prefsRepositoryProvider).set(_consolesKey, on ? 'on' : 'off');

/// One game's details from IGDB (launch day per platform). Null when IGDB
/// doesn't know it; an error when it can't be reached.
final gameDetailsProvider = FutureProvider.family<GameResult?, int>(
  (ref, igdbId) => ref.watch(gameSearchServiceProvider).game(igdbId),
  retry: noRetry,
);

/// The games IGDB calls similar to one, closest first.
final similarGamesProvider = FutureProvider.family<List<GameResult>, int>(
  (ref, igdbId) => ref.watch(gameSearchServiceProvider).similar(igdbId),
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
