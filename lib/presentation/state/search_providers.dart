import 'dart:async';

import 'keep_a_while.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../data/cloud/app_check.dart';
import '../../data/remote/game_search_service.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_guide.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/logic/library_query.dart' show normalize;
import '../../domain/logic/search_intent.dart';
import 'language_providers.dart';
import 'library_providers.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;
import 'movie_providers.dart' show Paged, PagedNotifier;
import '../../domain/catalog/platform_family.dart';
import '../../domain/entities/game_filters.dart';
import '../../domain/sunny/movie_result.dart' show ResultPage;
import 'page_store_provider.dart';

/// Set at build time: --dart-define=IGDB_PROXY_URL=https://.../igdb
const igdbProxyUrl = String.fromEnvironment('IGDB_PROXY_URL');

/// How the app asks its functions: saying it's the app (App Check).
final functionsClientProvider = Provider<http.Client>((ref) {
  final client = AppCheckClient();
  ref.onDispose(client.close);
  return client;
});

final gameSearchServiceProvider = Provider<GameSearchService>((ref) {
  if (igdbProxyUrl.isNotEmpty) {
    // Summaries in the language the app speaks (IGDB writes in English).
    final lang =
        ref.watch(appLanguageProvider).code ??
        PlatformDispatcher.instance.locale.languageCode;
    return HttpGameSearch(
      igdbProxyUrl,
      lang: lang,
      store: ref.watch(pageStoreProvider),
      client: ref.watch(functionsClientProvider),
    );
  }
  if (kDebugMode || kIsWeb) return DemoGameSearch();
  return const UnconfiguredGameSearch();
});

/// Never retried on its own: Riverpod's automatic retry keeps a failing
/// request "loading" forever. A failure shows, with a button to retry.
Duration? noRetry(int _, Object _) => null;

/// The year's shining worlds. Asked again each day the app stays alive.
final trendingProvider = FutureProvider<List<GameResult>>((ref) {
  ref.watch(todayProvider);
  return ref.watch(gameSearchServiceProvider).trending();
}, retry: noRetry);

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
    _pause = Timer(const Duration(milliseconds: 280), () => query.set(q));
  }

  /// Enter: searched now.
  void setNow(String value) {
    _pause?.cancel();
    state = value;
    final q = value.trim();
    ref.read(searchQueryProvider.notifier).set(q.length < 2 ? '' : q);
  }

  /// Words brought from elsewhere (another app, Biblioteca, the other
  /// ambiente): looked for with none of the filters left on here, which
  /// would hide what they name.
  void lookFor(String value) {
    ref.read(gameFiltersProvider.notifier).clear();
    setNow(value);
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
final gameDetailsProvider = FutureProvider.autoDispose.family<GameResult?, int>(
  (ref, igdbId) {
    keepAWhile(ref);
    return ref.watch(gameSearchServiceProvider).game(igdbId);
  },
  retry: noRetry,
);

/// How a game is walked and its achievements; null while it isn't known, or
/// when nobody has it (nothing is offered then, and nothing said).
final gameGuideProvider = FutureProvider.autoDispose.family<GameGuide?, int>((
  ref,
  igdbId,
) async {
  keepAWhile(ref);
  final service = ref.watch(gameSearchServiceProvider);
  return service is GuideSource ? (service as GuideSource).guide(igdbId) : null;
}, retry: noRetry);

/// The games IGDB calls similar to one, closest first.
final similarGamesProvider = FutureProvider.autoDispose
    .family<List<GameResult>, int>((ref, igdbId) {
      keepAWhile(ref);
      return ref.watch(gameSearchServiceProvider).similar(igdbId);
    }, retry: noRetry);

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

/// Buscar's filters (consoles, genre, era, order). They stay while the app
/// runs, so coming back finds them as left.
class GameFiltersNotifier extends Notifier<GameFilters> {
  @override
  GameFilters build() => const GameFilters();

  void set(GameFilters filters) => state = filters;

  void toggleFamily(PlatformFamily family) {
    final next = {...state.families};
    if (!next.remove(family)) next.add(family);
    state = state.copyWith(families: next);
  }

  void clear() => state = const GameFilters();
}

final gameFiltersProvider = NotifierProvider<GameFiltersNotifier, GameFilters>(
  GameFiltersNotifier.new,
);

/// What the words searched describe ("juegos de terror para PC"), if they
/// describe something instead of naming it.
final gameIntentProvider = Provider<SearchIntent?>(
  (ref) => SearchIntent.forGames(ref.watch(searchQueryProvider)),
);

/// Words that make no sense among games but do among films ("películas de
/// navidad"): what they ask of Sunny.
final gameIntentElsewhereProvider = Provider<SearchIntent?>((ref) {
  if (ref.watch(gameIntentProvider) != null) return null;
  final i = SearchIntent.forMovies(ref.watch(searchQueryProvider));
  return i != null && i.named ? i : null;
});

/// The words someone wanted searched as they are, though they describe
/// something. Other words are read again.
class AsTypedNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String query) => state = query;
}

final gameAsTypedProvider = NotifierProvider<AsTypedNotifier, String?>(
  AsTypedNotifier.new,
);

/// [i] as filters, over the ones already on.
GameFilters gameFiltersOf(SearchIntent i, GameFilters on) => on.copyWith(
  families: i.families.isEmpty ? null : i.families,
  genre: i.genre,
  era: i.era,
  festivity: i.festivity,
  sort: i.sort,
);

/// What Buscar shows: the words once typing pauses, and the filters. Words
/// that describe become filters themselves ([gameIntentProvider]).
final gameFeedProvider = Provider<GameFeed>((ref) {
  final query = ref.watch(searchQueryProvider);
  final filters = ref.watch(gameFiltersProvider);
  final intent = ref.watch(gameIntentProvider);
  if (intent != null &&
      intent.explores &&
      ref.watch(gameAsTypedProvider) != query) {
    return (query: '', filters: gameFiltersOf(intent, filters));
  }
  return (query: query, filters: filters);
});

/// A search or exploration, page by page as the grid nears its end.
class GameBrowseNotifier extends PagedNotifier<GameResult> {
  GameBrowseNotifier(this.feed);
  final GameFeed feed;
  late GameSearchService _service;

  /// Where each page starts: the backend says where the next one does.
  final _offsets = <int, int>{1: 0};

  @override
  Paged<GameResult> build() {
    _service = ref.watch(gameSearchServiceProvider);
    return super.build();
  }

  @override
  Future<ResultPage<GameResult>> fetch(int page) async {
    final p = await browseGames(
      _service,
      feed.query,
      feed.filters,
      offset: _offsets[page] ?? 0,
    );
    final next = p.next;
    if (next != null) _offsets[page + 1] = next;
    return ResultPage(
      p.results,
      page: page,
      totalPages: next == null ? page : page + 1,
      corrected: p.corrected,
    );
  }

  @override
  Object keyOf(GameResult r) => r.id;
}

final gameBrowsePagesProvider = NotifierProvider.autoDispose
    .family<GameBrowseNotifier, Paged<GameResult>, GameFeed>(
      GameBrowseNotifier.new,
    );

const _hideOwnedKey = 'search_hide_owned_games';

final _hideOwnedRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_hideOwnedKey),
);

/// Buscar leaves out the games already in the library (off unless turned on).
final gameSearchHideOwnedProvider = Provider<bool>(
  (ref) => ref.watch(_hideOwnedRawProvider).value == 'on',
);

Future<void> setGameSearchHideOwned(WidgetRef ref, bool on) =>
    ref.read(prefsRepositoryProvider).set(_hideOwnedKey, on ? 'on' : 'off');

const _recentKey = 'game_recent';

/// The last searches that led somewhere, newest first (kept on the phone).
final gameRecentSearchesProvider = StreamProvider<List<String>>(
  (ref) => ref
      .watch(prefsRepositoryProvider)
      .watch(_recentKey)
      .map(
        (raw) =>
            raw == null || raw.isEmpty ? const <String>[] : raw.split('\n'),
      ),
);

/// Keeps [query] at the head of the recent searches (at most 8).
Future<void> rememberGameSearch(WidgetRef ref, String query) async {
  final q = query.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (q.length < 2) return;
  final prefs = ref.read(prefsRepositoryProvider);
  final now = await prefs.watch(_recentKey).first;
  final list = [
    q,
    for (final r
        in (now == null || now.isEmpty ? const <String>[] : now.split('\n')))
      if (r.toLowerCase() != q.toLowerCase()) r,
  ].take(8);
  await prefs.set(_recentKey, list.join('\n'));
}

Future<void> forgetGameSearches(WidgetRef ref) =>
    ref.read(prefsRepositoryProvider).set(_recentKey, '');

/// A recent search tapped: the field takes it and searches at once.
class SearchPickNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void pick(String query) {
    state = null;
    state = query;
  }
}

final searchPickProvider = NotifierProvider<SearchPickNotifier, String?>(
  SearchPickNotifier.new,
);
