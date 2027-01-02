import 'dart:math' as math;
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;

import '../../domain/logic/festivity.dart';
import '../../domain/logic/fuzzy.dart';
import '../../domain/entities/game_filters.dart';
import '../../domain/entities/game_guide.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/entities/steam_game.dart';
import '../local/page_store.dart';

/// Finds games in IGDB, through Constelar's backend (functions/src/index.ts).
abstract interface class GameSearchService {
  Future<List<GameResult>> search(String query);

  /// Well-rated games from the last year, for the screen before typing.
  Future<List<GameResult>> trending();

  /// The games IGDB calls similar to [igdbId], closest first. Asked once per
  /// game: repeats come from memory.
  Future<List<GameResult>> similar(int igdbId);

  /// Asks ahead for [ids]' similar games, so the next tap is instant.
  /// Failures are ignored.
  Future<void> prefetchSimilar(Iterable<int> ids);

  /// One game with everything IGDB knows: its launch day on each platform.
  /// Asked once per game while the app runs.
  Future<GameResult?> game(int igdbId);
}

/// [map]'s answer for [key], made by [ask] if there's none; only the latest
/// answers stay in memory (a long session doesn't hold every game ever
/// opened): the rest are kept on the phone (keptAnswer). A failure is
/// forgotten, so it can be asked again.
Future<V> _latest<K, V>(
  Map<K, Future<V>> map,
  K key,
  Future<V> Function() ask,
) {
  final known = map.remove(key);
  if (known != null) return map[key] = known;
  final f = map[key] = ask();
  f.then<void>(
    (_) {},
    onError: (Object _) {
      if (identical(map[key], f)) map.remove(key);
    },
  );
  while (map.length > 60) {
    map.remove(map.keys.first);
  }
  return f;
}

/// Whether what's from [since] is less than [good] old at [now]; one from
/// the future (the phone's clock was changed) isn't.
bool _young(DateTime? since, DateTime now, Duration good) {
  if (since == null) return false;
  final age = now.difference(since);
  return !age.isNegative && age < good;
}

/// Remembers the latest games' similar games while the app runs, and
/// shares one request between callers asking at once. A failure is
/// forgotten, so it can be retried.
mixin _SimilarMemory {
  final _similar = <int, Future<List<GameResult>>>{};

  Future<List<GameResult>> fetchSimilar(int igdbId);

  Future<List<GameResult>> similar(int igdbId) =>
      _latest(_similar, igdbId, () => fetchSimilar(igdbId));

  Future<void> prefetchSimilar(Iterable<int> ids) async {
    await Future.wait([
      for (final id in ids) similar(id).then((_) {}, onError: (Object _) {}),
    ]);
  }
}

/// A backend that searches and explores with filters, a page at a time.
/// What IGDB knows around a world: the rest of its saga, a studio's worlds,
/// and how long many worlds take, in one question.
abstract interface class GameWorlds {
  /// Null when the world is alone in its series.
  Future<GameSaga?> saga(int igdbId);
  Future<GameStudio?> studio(int companyId);

  /// Each one's time, by IGDB id; the ones nobody reported, missing.
  Future<Map<int, TimeToBeat>> timesToBeat(Iterable<int> igdbIds);
}

/// A backend that knows how some games are walked, and their achievements.
abstract interface class GuideSource {
  /// Null when it has none of this one.
  Future<GameGuide?> guide(int igdbId);
}

/// A backend that can read a Steam library.
abstract interface class SteamSource {
  /// Whether it can right now (it needs Steam's own key).
  Future<bool> steamReady();

  /// [user]'s: a profile's link, its number or its custom name.
  Future<SteamShelf> steam(String user);
}

GameSaga? _sagaFrom(Map<String, dynamic> body) {
  final name = body['name'] as String?;
  final games = HttpGameSearch._results(body);
  return name == null || games.length < 2
      ? null
      : GameSaga(name: name, games: games);
}

GameStudio? _studioFrom(Map<String, dynamic> body) {
  final s = body['studio'] as Map<String, dynamic>?;
  if (s == null) return null;
  return GameStudio(
    id: (s['id'] as num).toInt(),
    name: s['name'] as String,
    logoId: s['logoId'] as String?,
    games: HttpGameSearch._results(body),
  );
}

/// A backend that can be asked past what the phone keeps.
abstract interface class GameNow {
  /// As [GameSearchService.game], but asked right now: never the copy kept
  /// on the phone nor the one of this session, and it fails if nobody
  /// answers. For what has to be today's (launch days).
  Future<GameResult?> gameNow(int igdbId);
}

abstract interface class GameBrowser {
  /// [query] may be '' to explore with [filters] alone.
  Future<GamePage> browse(String query, GameFilters filters, {int offset = 0});
}

/// A backend that knows how many worlds some filters leave.
abstract interface class GameCounter {
  /// About how many there are with [filters], without words.
  Future<int?> count(GameFilters filters);
}

/// Searches or explores with [service]; one that can't filter (an older
/// fake) searches as before and the phone filters what comes.
Future<GamePage> browseGames(
  GameSearchService service,
  String query,
  GameFilters filters, {
  int offset = 0,
  int? nowYear,
}) async {
  if (service case final GameBrowser b) {
    return b.browse(query, filters, offset: offset);
  }
  if (offset > 0) return const GamePage([]);
  final all = query.isEmpty
      ? await service.trending()
      : await service.search(query);
  final year = nowYear ?? DateTime.now().year;
  return GamePage([
    for (final r in all)
      if (filters.admits(r, nowYear: year)) r,
  ]);
}

/// The search isn't connected (no backend URL in this build).
class SearchNotConfigured implements Exception {
  const SearchNotConfigured();
}

/// The backend couldn't answer (offline, IGDB down, rate limited).
/// Why a search came back empty-handed, as the person can act on it.
enum SearchTrouble {
  /// The phone has no internet.
  offline,

  /// The search took too long (the function may have been asleep).
  slow,

  /// The search answered, but wrong.
  server,
}

class SearchFailed implements Exception {
  const SearchFailed(this.reason, [this.trouble = SearchTrouble.server]);

  /// A [SearchFailed] for a request that never got an answer.
  factory SearchFailed.network(Object e) => SearchFailed(
    'network: $e',
    _offline.hasMatch('$e') ? SearchTrouble.offline : SearchTrouble.server,
  );

  static final _offline = RegExp(
    'host lookup|network is unreachable|no address associated|'
    'socketexception|connection failed|connection abort',
    caseSensitive: false,
  );

  final String reason;
  final SearchTrouble trouble;
  @override
  String toString() => 'SearchFailed($reason)';
}

/// Remembers the latest games' details while the app runs; a failure is
/// forgotten, so it can be retried.
mixin _DetailsMemory {
  final _details = <int, Future<GameResult?>>{};

  Future<GameResult?> fetchGame(int igdbId);

  Future<GameResult?> game(int igdbId) =>
      _latest(_details, igdbId, () => fetchGame(igdbId));
}

/// Remembers searches and the trending list while the app runs: going
/// back from "hollow k" to "hollow" shows its results at once, with no
/// request. One request is shared between callers asking at once; a failure
/// is forgotten, so it can be retried. Only the latest searches are kept.
mixin _ListMemory {
  final _searches = <String, Future<List<GameResult>>>{};
  Future<List<GameResult>>? _trending;
  DateTime? _trendingSince;

  /// The clock, and how long the trending list is good: Android may keep
  /// the app alive for days.
  DateTime Function() get _now;
  static const _good = Duration(hours: 3);

  static const _keep = 40;

  Future<List<GameResult>> fetchSearch(String query);

  /// [again]: the one shown is no longer good; today's is waited for, not
  /// the copy kept on the phone.
  Future<List<GameResult>> fetchTrending({bool again = false});

  Future<List<GameResult>> search(String query) {
    final key = query.trim().toLowerCase();
    final known = _searches.remove(key);
    // The latest goes last, so the oldest is dropped first.
    final f = known ?? fetchSearch(query);
    _searches[key] = f;
    if (known == null) {
      f.catchError((Object _) {
        if (identical(_searches[key], f)) _searches.remove(key);
        return const <GameResult>[];
      });
      while (_searches.length > _keep) {
        _searches.remove(_searches.keys.first);
      }
    }
    return f;
  }

  Future<List<GameResult>> trending() {
    final known = _trending;
    if (known != null && _young(_trendingSince, _now(), _good)) return known;
    _trendingSince = _now();
    final f = _trending = fetchTrending(again: known != null);
    f.catchError((Object _) {
      if (identical(_trending, f)) _trending = null;
      return const <GameResult>[];
    });
    return f;
  }
}

class HttpGameSearch
    with _SimilarMemory, _DetailsMemory, _ListMemory
    implements
        GameSearchService,
        GameNow,
        GameBrowser,
        GameCounter,
        GameWorlds,
        GuideSource,
        SteamSource {
  HttpGameSearch(
    this.baseUrl, {
    this.lang = 'es',
    this.store,
    DateTime Function()? now,
    http.Client? client,
  }) : _client = client ?? http.Client(),
       _now = now ?? DateTime.now;

  /// Where the trending list and each game's details are kept between
  /// launches: they show at once, then they're refreshed.
  final PageStore? store;
  @override
  final DateTime Function() _now;

  /// The app's language: /game translates the summary into it.
  final String lang;

  /// e.g. `https://us-central1-PROJECT.cloudfunctions.net/igdb`
  final String baseUrl;
  final http.Client _client;

  @override
  Future<List<GameResult>> fetchSearch(String query) =>
      _list('/search', {'q': query, 'limit': '24'});

  @override
  Future<List<GameResult>> fetchTrending({bool again = false}) => keptAnswer(
    store: store,
    key: 'igdb:trending',
    fetch: () => _getText('/trending', {'limit': '18'}),
    parse: (text) => _results(jsonDecode(text) as Map<String, dynamic>),
    onFresh: (fresh) => _trending = Future.value(fresh),
    keepFor: again ? Duration.zero : const Duration(days: 3),
    now: _now,
  );

  @override
  Future<int?> count(GameFilters filters) async {
    final text = await _getText('/count', filters.toQuery());
    final body = jsonDecode(text) as Map<String, dynamic>;
    return (body['total'] as num?)?.toInt();
  }

  /// How long one of Explorar's rows is good without asking again.
  static const rowsFreshFor = Duration(hours: 3);

  /// Pages already asked for, for as long as a row is good: going back to a
  /// search shows it at once.
  final _pages = <String, Future<GamePage>>{};
  final _pagesSince = <String, DateTime>{};

  @override
  Future<GamePage> browse(String query, GameFilters filters, {int offset = 0}) {
    final params = {
      if (query.trim().isNotEmpty) 'q': query.trim(),
      ...filters.toQuery(),
      'offset': '$offset',
      'limit': '24',
    };
    final key = Uri(queryParameters: params).query;
    final known = _pages[key];
    if (known != null && _young(_pagesSince[key], _now(), rowsFreshFor)) {
      return known;
    }
    GamePage parse(String text) {
      final body = jsonDecode(text) as Map<String, dynamic>;
      // A backend that doesn't know festivities (or lengths) answers as if
      // none had been asked: nothing, rather than any game under "Navidad".
      return body['occasion'] != filters.festivity?.wire ||
              (body['length'] == 'short') != filters.short
          ? const GamePage([])
          : GamePage(
              [
                for (final r in body['results'] as List)
                  GameResult.fromJson(r as Map<String, dynamic>),
              ],
              next: (body['next'] as num?)?.toInt(),
              corrected: body['corrected'] as String?,
              soon: body['soon'] == true,
            );
    }

    // Without words it's one of Explorar's rows (or its "See all"): kept on
    // the phone, there at once the next time the app opens.
    final row = query.trim().isEmpty && offset < 72;
    final f = keptAnswer(
      store: row ? store : null,
      key: 'igdb:browse:$key',
      fetch: () => _getText('/browse', params),
      parse: parse,
      onFresh: (fresh) => _pages[key] = Future.value(fresh),
      // One that came empty (the backend half asleep) isn't trusted.
      whole: (text) => !text.contains('"results":[]'),
      freshFor: rowsFreshFor,
      // The app awake for hours: what was shown is on the screen still, so
      // it waits for today's (the copy, only if nobody answers).
      keepFor: known != null ? Duration.zero : const Duration(days: 3),
      now: _now,
    );
    _pages[key] = f;
    _pagesSince[key] = _now();
    void forget() {
      if (identical(_pages[key], f)) _pages.remove(key);
    }

    f.then<void>((p) {
      // Shown, and asked again the next time.
      if (p.soon) forget();
    }, onError: (Object _) => forget());
    while (_pages.length > 60) {
      final first = _pages.keys.first;
      _pages.remove(first);
      _pagesSince.remove(first);
    }
    return f;
  }

  @override
  Future<List<GameResult>> fetchSimilar(int igdbId) => keptAnswer(
    // Inicio and Explorar show one's on opening: kept on the phone.
    store: store,
    key: 'igdb:similar:$igdbId',
    fetch: () => _getText('/similar', {'id': '$igdbId', 'limit': '12'}),
    parse: (text) => _results(jsonDecode(text) as Map<String, dynamic>),
    keepFor: const Duration(days: 7),
    freshFor: const Duration(days: 1),
    now: _now,
  );

  @override
  Future<GameResult?> fetchGame(int igdbId) => keptAnswer(
    // Kept on the phone a week: a game opens with everything at once.
    store: store,
    key: _gameKey(igdbId),
    fetch: () => _gameText(igdbId),
    parse: _parseGame,
    onFresh: (fresh) => _details[igdbId] = Future.value(fresh),
    keepFor: const Duration(days: 7),
    now: _now,
  );

  String _gameKey(int igdbId) => 'igdb:game:$lang:$igdbId';

  Future<String> _gameText(int igdbId) =>
      _getText('/game', {'id': '$igdbId', 'lang': lang});

  static GameResult? _parseGame(String text) {
    final g = (jsonDecode(text) as Map<String, dynamic>)['game'];
    return g == null ? null : GameResult.fromJson(g as Map<String, dynamic>);
  }

  @override
  Future<GameResult?> gameNow(int igdbId) async {
    final text = await _gameText(igdbId);
    final game = _parseGame(text);
    // Its page opens with it too.
    unawaited(store?.write(_gameKey(igdbId), text));
    if (_details.containsKey(igdbId)) _details[igdbId] = Future.value(game);
    return game;
  }

  @override
  Future<bool> steamReady() async =>
      (await _get('/steam', const {}))['ready'] == true;

  /// Asked once: a library is a dozen questions to Steam and IGDB, so it's
  /// given longer, and a failure is the person's to try again.
  @override
  Future<SteamShelf> steam(String user) async {
    final uri = Uri.parse('$baseUrl/steam')
        .replace(queryParameters: {'user': user});
    final body = await _getOnce(uri, const Duration(seconds: 30));
    return SteamShelf.fromJson(jsonDecode(body) as Map<String, dynamic>);
  }

  final _guides = <int, Future<GameGuide?>>{};

  @override
  Future<GameGuide?> guide(int igdbId) => _latest(
    _guides,
    igdbId,
    () => keptAnswer(
      store: store,
      key: 'igdb:guide2:$lang:$igdbId',
      fetch: () => _getText('/guide', {'id': '$igdbId', 'lang': lang}),
      parse: (text) =>
          GameGuide.of((jsonDecode(text) as Map<String, dynamic>)['guide']),
      onFresh: (fresh) => _guides[igdbId] = Future.value(fresh),
      // A game's way doesn't change: a month, and even older with nobody
      // to ask.
      keepFor: const Duration(days: 30),
      freshFor: const Duration(days: 7),
      // One with no way yet may get it any day: shown, and asked again.
      settled: (text) => text.contains('"ways":[{'),
      now: _now,
    ),
  );

  final _sagas = <int, Future<GameSaga?>>{};
  final _studios = <int, Future<GameStudio?>>{};

  @override
  Future<GameSaga?> saga(int igdbId) => _latest(
    _sagas,
    igdbId,
    () => keptAnswer(
      store: store,
      key: 'igdb:saga:$igdbId',
      fetch: () => _getText('/saga', {'id': '$igdbId'}),
      parse: (text) => _sagaFrom(jsonDecode(text) as Map<String, dynamic>),
      onFresh: (fresh) => _sagas[igdbId] = Future.value(fresh),
      keepFor: const Duration(days: 7),
      now: _now,
    ),
  );

  @override
  Future<GameStudio?> studio(int companyId) => _latest(
    _studios,
    companyId,
    () => keptAnswer(
      store: store,
      key: 'igdb:studio:$companyId',
      fetch: () => _getText('/studio', {'id': '$companyId'}),
      parse: (text) => _studioFrom(jsonDecode(text) as Map<String, dynamic>),
      onFresh: (fresh) => _studios[companyId] = Future.value(fresh),
      keepFor: const Duration(days: 7),
      now: _now,
    ),
  );

  /// Times already known while the app runs (null: asked, none reported).
  final _times = <int, TimeToBeat?>{};

  @override
  Future<Map<int, TimeToBeat>> timesToBeat(Iterable<int> igdbIds) async {
    final ids = igdbIds.toSet();
    final missing = [
      for (final id in ids)
        if (!_times.containsKey(id)) id,
    ]..sort();
    // Fifty at a time, all at once.
    await Future.wait([
      for (var i = 0; i < missing.length; i += 50)
        _askTimes(missing.sublist(i, math.min(i + 50, missing.length))),
    ]);
    return {for (final id in ids) id: ?_times[id]};
  }

  Future<void> _askTimes(List<int> ids) async {
    final found = await keptAnswer(
      store: store,
      key: 'igdb:ttb:${ids.join(',')}',
      fetch: () => _getText('/ttb', {'ids': ids.join(',')}),
      parse: (text) {
        final times =
            (jsonDecode(text) as Map<String, dynamic>)['times'] as Map;
        return {
          for (final MapEntry(:key, :value) in times.entries)
            ?int.tryParse('$key'): ?TimeToBeat.fromJson(value),
        };
      },
      keepFor: const Duration(days: 7),
      now: _now,
    );
    for (final id in ids) {
      _times[id] = found[id];
    }
  }

  Future<List<GameResult>> _list(
    String path,
    Map<String, String> params,
  ) async => _results(await _get(path, params));

  static List<GameResult> _results(Map<String, dynamic> body) => [
    for (final r in body['results'] as List)
      GameResult.fromJson(r as Map<String, dynamic>),
  ];

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> params,
  ) async => jsonDecode(await _getText(path, params)) as Map<String, dynamic>;

  Future<String> _getText(String path, Map<String, String> params) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: params);
    // A hiccup (IGDB busy, a function waking up) is asked once more before
    // the screen says it couldn't reach Asobi; no internet, or a request
    // that already waited its whole time, is said at once.
    for (var attempt = 0; ; attempt++) {
      try {
        return await _getOnce(uri);
      } on SearchFailed catch (e) {
        // 400 is a question that makes no sense: asking again won't help.
        if (attempt > 0 ||
            e.trouble != SearchTrouble.server ||
            e.reason == 'http 400') {
          rethrow;
        }
        await Future<void>.delayed(retryPause);
      }
    }
  }

  /// How long a failed request waits before it's asked again.
  @visibleForTesting
  Duration retryPause = const Duration(milliseconds: 700);

  Future<String> _getOnce(
    Uri uri, [
    Duration patience = const Duration(seconds: 15),
  ]) async {
    final http.Response res;
    try {
      // Room for the first request after a while, which wakes the function
      // up; past it, the screen offers to try again.
      res = await _client.get(uri).timeout(patience);
    } on TimeoutException {
      throw const SearchFailed('timeout', SearchTrouble.slow);
    } on Exception catch (e) {
      throw SearchFailed.network(e);
    }
    if (res.statusCode != 200) throw SearchFailed('http ${res.statusCode}');
    return utf8.decode(res.bodyBytes);
  }
}

class UnconfiguredGameSearch implements GameSearchService {
  const UnconfiguredGameSearch();
  @override
  Future<List<GameResult>> search(String query) =>
      Future.error(const SearchNotConfigured());
  @override
  Future<List<GameResult>> trending() =>
      Future.error(const SearchNotConfigured());
  @override
  Future<List<GameResult>> similar(int igdbId) =>
      Future.error(const SearchNotConfigured());
  @override
  Future<void> prefetchSimilar(Iterable<int> ids) async {}
  @override
  Future<GameResult?> game(int igdbId) =>
      Future.error(const SearchNotConfigured());
}

/// A tiny offline catalog so the search screen can be designed and tested
/// before the backend exists. Debug and web preview only.
class DemoGameSearch
    with _SimilarMemory, _DetailsMemory
    implements GameSearchService, GameBrowser, GameWorlds, SteamSource {
  DemoGameSearch();

  @override
  Future<bool> steamReady() async => true;

  /// A library, the demo way: the catalog's, some played, one unknown.
  @override
  Future<SteamShelf> steam(String user) async {
    if (user == 'nadie') {
      return const SteamShelf([], trouble: SteamTrouble.missing);
    }
    if (user == 'privado') {
      return const SteamShelf([], trouble: SteamTrouble.private);
    }
    return SteamShelf([
      for (final (i, g) in _games.indexed)
        SteamGame(
          name: g.name,
          minutes: i.isEven ? 3000 - i * 130 : 0,
          lastPlayed: i.isEven
              ? DateTime.now().subtract(Duration(days: i * 12))
              : null,
          result: g,
        ),
      const SteamGame(name: 'Mundo sin mapa', minutes: 95),
    ]);
  }

  /// A saga, the demo way: the catalog's games sharing the first word of
  /// the name ("Hollow Knight" and "Hollow Knight: Silksong").
  @override
  Future<GameSaga?> saga(int igdbId) async {
    final seed = _games.where((g) => g.id == igdbId).firstOrNull;
    if (seed == null) return null;
    final word = seed.name.split(' ').first.toLowerCase();
    final games = [
      for (final g in _games)
        if (g.name.toLowerCase().startsWith(word)) g,
    ]..sort((a, b) => (a.year ?? 9999).compareTo(b.year ?? 9999));
    return games.length < 2 ? null : GameSaga(name: seed.name, games: games);
  }

  @override
  Future<GameStudio?> studio(int companyId) async => GameStudio(
    id: companyId,
    name: 'Estudio',
    games: _games.take(6).toList(),
  );

  /// Times, the demo way: from each one's genres, roughly.
  @override
  Future<Map<int, TimeToBeat>> timesToBeat(Iterable<int> igdbIds) async => {
    for (final id in igdbIds)
      id: TimeToBeat(
        main: 8.0 + id % 40,
        extras: 14.0 + id % 50,
        complete: 20.0 + id % 70,
        count: 10,
      ),
  };

  /// The demo catalog, filtered on the phone: all in one page.
  @override
  Future<GamePage> browse(
    String query,
    GameFilters filters, {
    int offset = 0,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (offset > 0) return const GamePage([]);
    var q = query.trim().toLowerCase();
    final year = DateTime.now().year;
    // Mistyped, as the backend forgives it: "holow nite".
    String? corrected;
    if (q.isNotEmpty && !_games.any((g) => g.name.toLowerCase().contains(q))) {
      corrected = fuzzyCorrect(q, _games.map((g) => g.name));
      if (corrected != null) q = corrected.toLowerCase();
    }
    final festive = filters.festivity;
    final rest = filters.copyWith(clearFestivity: true);
    final found = [
      for (final g in _games)
        if ((q.isEmpty || g.name.toLowerCase().contains(q)) &&
            (festive == null || _festive[festive]!.contains(g.id)) &&
            rest.admits(g, nowYear: year))
          g,
    ];
    switch (filters.sort) {
      case GameSort.rating:
        found.sort((a, b) => (b.rating ?? -1).compareTo(a.rating ?? -1));
      case GameSort.newest:
        found.sort((a, b) => (b.year ?? -1).compareTo(a.year ?? -1));
      case _:
    }
    return GamePage(found, corrected: corrected);
  }

  /// What of the demo catalog goes with each time of the year.
  static const _festive = {
    Festivity.christmas: {9101, 9102, 9103, 9104, 9010, 26226},
    Festivity.newYear: {9105, 9106, 9010, 9008},
    Festivity.valentine: {9107, 9010, 9001, 7346},
    Festivity.halloween: {132181, 9013, 9011, 14593, 9009, 9003},
  };

  static const _games = [
    GameResult(
      id: 14593,
      name: 'Hollow Knight',
      year: 2017,
      genres: ['Metroidvania', 'Acción', 'Indie'],
      platforms: ['PC', 'Switch', 'PlayStation 4', 'Xbox One'],
      rating: 90,
      summary: 'Bajo la ciudad caída de Hallownest yace un reino de insectos y héroes.',
    ),
    GameResult(
      id: 119133,
      name: 'Elden Ring',
      year: 2022,
      genres: ['Soulslike', 'Mundo abierto', 'RPG'],
      platforms: [
        'PC',
        'PlayStation 5',
        'PlayStation 4',
        'Xbox Series X',
        'Xbox Series S',
      ],
      rating: 95,
      summary: 'Levántate, Sinluz, y que la gracia guíe tus pasos.',
    ),
    GameResult(
      id: 26226,
      name: 'Celeste',
      year: 2018,
      genres: ['Plataformas', 'Indie'],
      platforms: ['PC', 'Switch'],
      rating: 92,
    ),
    GameResult(
      id: 113112,
      name: 'Hades',
      year: 2020,
      genres: ['Roguelike', 'Acción', 'Indie'],
      platforms: ['PC', 'Switch'],
      rating: 93,
    ),
    GameResult(
      id: 11133,
      name: 'Outer Wilds',
      year: 2019,
      genres: ['Aventura', 'Puzzle'],
      platforms: ['PC', 'PlayStation 4'],
      rating: 91,
    ),
    GameResult(
      id: 1942,
      name: 'The Witcher 3: Wild Hunt',
      year: 2015,
      genres: ['Mundo abierto', 'RPG'],
      platforms: ['PC', 'PlayStation 4', 'Switch'],
      rating: 92,
    ),
    GameResult(
      id: 7346,
      name: 'The Legend of Zelda: Breath of the Wild',
      year: 2017,
      genres: ['Mundo abierto', 'Aventura'],
      platforms: ['Switch'],
      rating: 96,
    ),
    GameResult(
      id: 18866,
      name: 'Silksong',
      year: 2025,
      genres: ['Metroidvania', 'Indie'],
      platforms: ['PC', 'Switch 2', 'Switch'],
      rating: 91,
    ),
    GameResult(
      id: 132181,
      name: 'Resident Evil 4',
      year: 2023,
      genres: ['Terror', 'Acción'],
      platforms: ['PC', 'PlayStation 5'],
      rating: 90,
    ),
    GameResult(
      id: 9001,
      name: 'Ori and the Will of the Wisps',
      year: 2020,
      genres: ['Metroidvania', 'Plataformas', 'Indie'],
      platforms: ['PC', 'Switch'],
      rating: 90,
    ),
    GameResult(
      id: 9002,
      name: 'Dead Cells',
      year: 2018,
      genres: ['Roguelike', 'Metroidvania', 'Acción', 'Indie'],
      platforms: ['PC', 'Switch'],
      rating: 89,
    ),
    GameResult(
      id: 9003,
      name: 'Blasphemous',
      year: 2019,
      genres: ['Metroidvania', 'Soulslike', 'Indie'],
      platforms: ['PC', 'Switch'],
      rating: 80,
    ),
    GameResult(
      id: 9004,
      name: 'Dark Souls III',
      year: 2016,
      genres: ['Soulslike', 'RPG', 'Acción'],
      platforms: ['PC', 'PlayStation 4'],
      rating: 89,
    ),
    GameResult(
      id: 9005,
      name: 'Sekiro: Shadows Die Twice',
      year: 2019,
      genres: ['Soulslike', 'Acción'],
      platforms: ['PC', 'PlayStation 4'],
      rating: 91,
    ),
    GameResult(
      id: 9006,
      name: 'Hyper Light Drifter',
      year: 2016,
      genres: ['Acción', 'Aventura', 'Indie'],
      platforms: ['PC', 'Switch'],
      rating: 86,
    ),
    GameResult(
      id: 9007,
      name: 'Slay the Spire',
      year: 2019,
      genres: ['Roguelike', 'Estrategia', 'Indie'],
      platforms: ['PC', 'Switch'],
      rating: 89,
    ),
    GameResult(
      id: 9008,
      name: 'Cuphead',
      year: 2017,
      genres: ['Plataformas', 'Acción', 'Indie'],
      platforms: ['PC', 'Switch'],
      rating: 87,
    ),
    GameResult(
      id: 9009,
      name: 'Inside',
      year: 2016,
      genres: ['Plataformas', 'Puzzle', 'Indie'],
      platforms: ['PC', 'Switch'],
      rating: 91,
    ),
    GameResult(
      id: 9010,
      name: 'Stardew Valley',
      year: 2016,
      genres: ['Simulación', 'RPG', 'Indie'],
      platforms: ['PC', 'Switch', 'Móvil'],
      rating: 88,
    ),
    GameResult(
      id: 9011,
      name: 'Bloodborne',
      year: 2015,
      genres: ['Soulslike', 'Terror', 'RPG'],
      platforms: ['PlayStation 4'],
      rating: 92,
    ),
    GameResult(
      id: 9012,
      name: 'Horizon Zero Dawn',
      year: 2017,
      genres: ['Mundo abierto', 'RPG', 'Acción'],
      platforms: ['PC', 'PlayStation 4'],
      rating: 88,
    ),
    GameResult(
      id: 9013,
      name: 'Dead Space',
      year: 2023,
      genres: ['Terror', 'Shooter'],
      platforms: ['PC', 'PlayStation 5'],
      rating: 88,
    ),
    GameResult(
      id: 9014,
      name: 'Return of the Obra Dinn',
      year: 2018,
      genres: ['Puzzle', 'Aventura', 'Indie'],
      platforms: ['PC', 'Switch'],
      rating: 89,
    ),
    GameResult(
      id: 9101,
      name: 'Batman: Arkham Origins',
      year: 2013,
      genres: ['Acción', 'Mundo abierto'],
      platforms: ['PC'],
      rating: 76,
    ),
    GameResult(
      id: 9102,
      name: "Marvel's Spider-Man: Miles Morales",
      year: 2020,
      genres: ['Acción', 'Mundo abierto'],
      platforms: ['PC', 'PlayStation 5', 'PlayStation 4'],
      rating: 86,
    ),
    GameResult(
      id: 9103,
      name: 'Animal Crossing: New Horizons',
      year: 2020,
      genres: ['Simulación', 'Multijugador'],
      platforms: ['Switch'],
      rating: 89,
    ),
    GameResult(
      id: 9104,
      name: 'Christmas NiGHTS into Dreams',
      year: 1996,
      genres: ['Acción'],
      platforms: ['Retro'],
      rating: 80,
    ),
    GameResult(
      id: 9105,
      name: 'Overcooked! 2',
      year: 2018,
      genres: ['Multijugador', 'Simulación'],
      platforms: ['PC', 'Switch', 'PlayStation 4'],
      rating: 81,
    ),
    GameResult(
      id: 9106,
      name: 'Super Mario Party Jamboree',
      year: 2024,
      genres: ['Multijugador'],
      platforms: ['Switch'],
      rating: 82,
    ),
    GameResult(
      id: 9107,
      name: 'Florence',
      year: 2018,
      genres: ['Narrativo', 'Indie'],
      platforms: ['PC', 'Switch', 'Móvil'],
      rating: 84,
    ),
  ];

  @override
  Future<List<GameResult>> search(String query) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final q = query.toLowerCase();
    return [
      for (final g in _games)
        if (g.name.toLowerCase().contains(q)) g,
    ];
  }

  @override
  Future<List<GameResult>> trending() async => _games.take(6).toList();

  /// Similar, the demo way: the catalog's games sharing the most genres.
  @override
  Future<List<GameResult>> fetchSimilar(int igdbId) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final seed = _games.where((g) => g.id == igdbId).firstOrNull;
    if (seed == null) return const [];
    int shared(GameResult g) => g.genres.where(seed.genres.contains).length;
    final out = [
      for (final g in _games)
        if (g.id != igdbId && shared(g) > 0) g,
    ]..sort((a, b) => shared(b).compareTo(shared(a)));
    return out.take(8).toList();
  }

  /// Details, the demo way: invented launch days (PC and PlayStation first,
  /// Switch a year later), only to see the screens.
  @override
  Future<GameResult?> fetchGame(int igdbId) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final g = _games.where((g) => g.id == igdbId).firstOrNull;
    if (g == null || g.year == null) return g;
    final first = DateTime(g.year!, 2, 24);
    final releases = [
      for (final p in g.platforms)
        GameRelease(
          platform: p == 'PC' ? 'PC (Windows)' : p,
          date: p.startsWith('Switch') ? DateTime(g.year! + 1, 6, 12) : first,
        ),
    ]..sort((a, b) => a.date!.compareTo(b.date!));
    return GameResult(
      id: g.id,
      name: g.name,
      year: g.year,
      coverId: g.coverId,
      genres: g.genres,
      platforms: g.platforms,
      rating: g.rating,
      summary: g.summary,
      releaseDate: first,
      platformNames: [for (final r in releases) r.platform],
      releases: releases,
    );
  }

  /// The demo catalog's entry with this title, for library games added by hand.
  GameResult? byTitle(String title) => _games
      .where((g) => g.name.toLowerCase() == title.toLowerCase())
      .firstOrNull;
}
