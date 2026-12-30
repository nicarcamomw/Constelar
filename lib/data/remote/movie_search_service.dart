import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;

import '../../domain/logic/festivity.dart';
import '../../domain/sunny/movie_filters.dart';
import '../../domain/sunny/movie_result.dart';
import '../local/page_store.dart';
import 'gathered.dart';
import 'game_search_service.dart'
    show SearchFailed, SearchNotConfigured, SearchTrouble;

export 'game_search_service.dart'
    show SearchFailed, SearchNotConfigured, SearchTrouble;

/// Finds movies and series in TMDB, through Constelar's backend
/// (functions/src/tmdb.ts).
abstract interface class MovieSearchService {
  /// Movies and series together; only series ([series] true) or only
  /// movies (false) when asked, so a narrowed search still fills the grid.
  Future<ResultPage<MovieResult>> search(
    String query, {
    bool? series,
    int page = 1,
  });

  /// This week's movies and series (or only one kind), for the screen
  /// before typing.
  Future<ResultPage<MovieResult>> trending({bool? series, int page = 1});

  /// A genre's most popular (a Sunny genre key, see MovieGenres).
  Future<ResultPage<MovieResult>> discover(
    String genre, {
    bool? series,
    int page = 1,
  });

  /// Titles with [filters] (and words, a genre, one kind), page by page.
  Future<ResultPage<MovieResult>> browse(
    String query, {
    String? genre,
    bool? series,
    required MovieFilters filters,
    int page = 1,
  });

  /// The streaming services in the app's country, the biggest first, for
  /// the Plataforma filter. Asked once.
  Future<List<Streamer>> streamers();

  /// People by name; the popular ones for an empty [query].
  Future<ResultPage<PersonResult>> people(String query, {int page = 1});

  /// Someone and their titles. Asked once per person.
  Future<PersonWorks?> person(int id);

  /// Where [title] streams in the app's country (subscription first, then
  /// free), for the logos on posters. Titles asked together go in one
  /// request; each is asked once.
  Future<List<WatchProvider>> streaming(TitleRef title);

  /// A movie's length or a series' episodes, for the line under its poster.
  /// Titles asked together go in one request; each is asked once.
  Future<TitleFacts> facts(TitleRef title);

  /// TMDB's recommendations for [tmdbId] (a series' when [series]). Asked
  /// once per title.
  Future<List<MovieResult>> similar(int tmdbId, {bool series = false});

  /// The movies of the saga [id] (MovieResult.sagas), as they came out. Asked
  /// once per saga.
  Future<List<MovieResult>> saga(String id);

  /// One movie (or series) with everything TMDB knows, and IMDb's rating.
  /// Asked once per title while the app runs.
  Future<MovieResult?> movie(int tmdbId, {bool series = false});

  /// The movie or series IMDb knows as [imdbId] (`tt1160419`); null when
  /// TMDB doesn't know it by that.
  Future<MovieResult?> byImdb(String imdbId);

  /// Season [number] of the series [tmdbId]: its episodes, each with its
  /// name. Asked once per season.
  Future<List<EpisodeInfo>> season(int tmdbId, int number);
}

/// A backend that can be asked past what the phone keeps.
abstract interface class MovieNow {
  /// As [MovieSearchService.movie], but asked right now: never the copy
  /// kept on the phone nor the one of this session, and it fails if nobody
  /// answers. For what has to be today's (new episodes, launch days).
  Future<MovieResult?> movieNow(int tmdbId, {bool series = false});
}

/// Remembers answers for as long as the app runs, sharing one request
/// between callers asking at once. A failure is forgotten, so it can be
/// retried.
class _Memo<K, V> {
  _Memo({this.good, this.now = DateTime.now, this.passing});

  /// How long an answer is good; past it, it's asked again (null: for as
  /// long as the app runs). Android may keep the app alive for days.
  final Duration? good;
  final DateTime Function() now;

  /// An answer for now only: shown, and asked again the next time.
  final bool Function(V)? passing;
  final _since = <K, DateTime>{};

  /// Only the latest answers stay in memory (a long session doesn't hold
  /// every title ever opened); the rest are on the phone (keptAnswer).
  static const _keep = 60;

  final _map = <K, Future<V>>{};

  Future<V> call(K key, Future<V> Function() ask) {
    final known = _map.remove(key);
    if (known != null && !_old(key)) return _map[key] = known;
    final f = ask();
    void forget() {
      if (identical(_map[key], f)) _map.remove(key);
    }

    f.then<void>((v) {
      if (passing?.call(v) ?? false) forget();
    }, onError: (Object _) => forget());
    _map[key] = f;
    _since[key] = now();
    _trim();
    return f;
  }

  /// Whether [key] had an answer that's no longer good: whoever asks again
  /// wants today's, not the copy kept on the phone.
  bool outdated(K key) => _map.containsKey(key) && _old(key);

  bool _old(K key) {
    final good = this.good, since = _since[key];
    if (good == null || since == null) return false;
    final age = now().difference(since);
    return age.isNegative || age >= good;
  }

  /// [value] answers [key] from now on (a fresher copy came).
  void put(K key, V value) {
    _map.remove(key);
    _map[key] = Future.value(value);
    _since[key] = now();
    _trim();
  }

  /// The same, only if it had one: what nobody opened isn't remembered.
  void putIfKnown(K key, V value) {
    if (_map.containsKey(key)) _map[key] = Future.value(value);
  }

  void _trim() {
    while (_map.length > _keep) {
      final first = _map.keys.first;
      _map.remove(first);
      _since.remove(first);
    }
  }
}

class HttpMovieSearch implements MovieSearchService, MovieNow {
  HttpMovieSearch(
    this.baseUrl, {
    required this.lang,
    this.region = 'CL',
    this.store,
    DateTime Function()? now,
    http.Client? client,
  }) : _client = client ?? http.Client(),
       _now = now ?? DateTime.now;

  /// e.g. `https://us-central1-PROJECT.cloudfunctions.net/tmdb`
  final String baseUrl;

  /// The app's language (es, en, ja): titles and summaries come in it.
  final String lang;

  /// The phone's country (CL, MX...): where to watch is asked for it.
  final String region;

  /// Where this week's lists, each genre's first page, Explorar's rows and
  /// each title's details are kept between launches: they show at once, then
  /// they're refreshed.
  final PageStore? store;
  final DateTime Function() _now;
  final http.Client _client;

  final _similar = _Memo<String, List<MovieResult>>();
  final _sagas = _Memo<String, List<MovieResult>>();

  /// How long a title's page is good while the app runs: past it, its next
  /// opening asks again (new episodes, where to watch it).
  static const _pageGood = Duration(hours: 12);
  late final _details = _Memo<String, MovieResult?>(good: _pageGood, now: _now);
  late final _seasons = _Memo<String, List<EpisodeInfo>>(
    good: _pageGood,
    now: _now,
  );
  final _people = _Memo<int, PersonWorks?>();

  /// Pages already seen, for as long as a row is good: going back to one
  /// (or switching the kind back) is instant.
  late final _pages = _Memo<String, ResultPage<MovieResult>>(
    good: rowsFreshFor,
    now: _now,
    passing: (p) => p.soon,
  );
  final _peoplePages = _Memo<String, ResultPage<PersonResult>>();

  static String? _type(bool? series) =>
      series == null ? null : (series ? 'tv' : 'movie');

  static String _clean(String query) =>
      query.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();

  @override
  Future<ResultPage<MovieResult>> search(
    String query, {
    bool? series,
    int page = 1,
  }) {
    final q = _clean(query);
    final type = _type(series);
    return _pages(
      's:${type ?? 'all'}:$page:$q',
      () => _page('/search', {'q': q, 'type': ?type}, page),
    );
  }

  @override
  Future<ResultPage<MovieResult>> trending({bool? series, int page = 1}) {
    final type = _type(series);
    final key = 't:${type ?? 'all'}:$page';
    // Looked at before the memory takes it as asked.
    final again = _pages.outdated(key);
    return _pages(
      key,
      () => _page(
        '/trending',
        {'type': ?type},
        page,
        keepAs: page == 1 ? key : null,
        again: again,
      ),
    );
  }

  @override
  Future<ResultPage<MovieResult>> discover(
    String genre, {
    bool? series,
    int page = 1,
  }) {
    final type = _type(series);
    final key = 'd:${type ?? 'all'}:$genre:$page';
    // Looked at before the memory takes it as asked.
    final again = _pages.outdated(key);
    return _pages(
      key,
      () => _page(
        '/discover',
        {'genre': genre, 'type': ?type},
        page,
        keepAs: page == 1 ? key : null,
        again: again,
      ),
    );
  }

  /// How long one of Explorar's rows is good without asking again: as long
  /// as the backend itself keeps it.
  static const rowsFreshFor = Duration(hours: 3);

  @override
  Future<ResultPage<MovieResult>> browse(
    String query, {
    String? genre,
    bool? series,
    required MovieFilters filters,
    int page = 1,
  }) {
    final q = _clean(query);
    final type = _type(series);
    final f = filters.toQuery();
    final key =
        'b:${type ?? 'all'}:${genre ?? ''}:'
        '${[for (final e in f.entries) '${e.key}=${e.value}'].join('&')}:'
        '$page:$q';
    // Looked at before the memory takes it as asked.
    final again = _pages.outdated(key);
    return _pages(
      key,
      () => _page(
        '/browse',
        {
          if (q.isNotEmpty) 'q': q,
          'type': ?type,
          'genre': ?genre,
          ...f,
          'region': region,
        },
        page,
        occasion: filters.festivity?.wire,
        short: filters.short,
        // Without words it's one of Explorar's rows (or its "See all"):
        // there at once the next time the app opens.
        keepAs: q.isEmpty && page <= 3 ? key : null,
        freshFor: rowsFreshFor,
        again: again,
      ),
    );
  }

  Future<List<Streamer>>? _streamers;

  @override
  Future<List<Streamer>> streamers() {
    final known = _streamers;
    if (known != null) return known;
    // Kept on the phone: three of Explorar's rows wait for it.
    final f = _streamers = keptAnswer(
      store: store,
      key: 'tmdb:streamers:$region',
      fetch: () => _getText('/streamers', {'region': region}),
      parse: (text) => [
        for (final p in _decode(text)['providers'] as List? ?? const [])
          Streamer.fromJson(p as Map<String, dynamic>),
      ],
      whole: (text) => !text.contains('"providers":[]'),
      keepFor: const Duration(days: 7),
      freshFor: const Duration(days: 1),
      now: _now,
    );
    f.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_streamers, f)) _streamers = null;
      },
    );
    return f;
  }

  @override
  Future<ResultPage<PersonResult>> people(String query, {int page = 1}) {
    final q = _clean(query);
    return _peoplePages('$page:$q', () async {
      final body = await _get('/people', {
        if (q.isNotEmpty) 'q': q,
        if (page > 1) 'page': '$page',
      });
      return ResultPage(
        [
          for (final p in body['people'] as List? ?? const [])
            PersonResult.fromJson(p as Map<String, dynamic>),
        ],
        page: body['page'] as int? ?? page,
        totalPages: body['totalPages'] as int? ?? 1,
      );
    });
  }

  @override
  Future<PersonWorks?> person(int id) => _people(id, () async {
    final body = await _get('/person', {'id': '$id'});
    final p = body['person'];
    if (p == null) return null;
    return PersonWorks(
      person: PersonResult.fromJson(p as Map<String, dynamic>),
      works: _results(body),
    );
  });

  // ── Streaming logos and lengths, gathered and asked together ──

  static String _key(TitleRef t) => '${t.series ? 'tv' : 'movie'}:${t.id}';

  late final _streaming = Gathered<List<WatchProvider>>(
    store: store,
    name: 'tmdb:$region:providers',
    freshFor: const Duration(days: 1),
    now: _now,
    ask: (keys) async =>
        (await _get('/providers', {
              'items': keys.join(','),
              'region': region,
            }))['providers']
            as Map<String, dynamic>? ??
        const {},
    parse: (raw) => raw is List
        ? [
            for (final p in raw)
              WatchProvider.fromJson(p as Map<String, dynamic>),
          ]
        : null,
  );

  @override
  Future<List<WatchProvider>> streaming(TitleRef title) =>
      _streaming(_key(title));

  late final _facts = Gathered<TitleFacts>(
    store: store,
    name: 'tmdb:facts',
    // A film's length stays; a series gains episodes.
    freshFor: const Duration(days: 3),
    now: _now,
    ask: (keys) async =>
        (await _get('/facts', {'items': keys.join(',')}))['facts']
            as Map<String, dynamic>? ??
        const {},
    parse: (raw) {
      if (raw is! Map) return null;
      int? n(Object? v) => v is num && v > 0 ? v.toInt() : null;
      return (runtime: n(raw['runtime']), episodes: n(raw['episodes']));
    },
  );

  @override
  Future<TitleFacts> facts(TitleRef title) =>
      _facts(_key(title))
          .onError((Object _, _) => (runtime: null, episodes: null));

  @override
  Future<List<MovieResult>> similar(int tmdbId, {bool series = false}) =>
      _similar(
        '${series ? 'tv' : 'movie'}:$tmdbId',
        () => keptAnswer(
          store: store,
          key: 'tmdb:$lang:similar:${series ? 'tv' : 'movie'}:$tmdbId',
          fetch: () => _getText('/similar', {
            'id': '$tmdbId',
            'limit': '12',
            if (series) 'type': 'tv',
          }),
          parse: (text) => _results(_decode(text)),
          keepFor: const Duration(days: 7),
          freshFor: const Duration(days: 1),
          now: _now,
        ),
      );

  @override
  Future<List<MovieResult>> saga(String id) => _sagas(
    id,
    () => keptAnswer(
      // Kept on the phone: the next of its movies opens with it there.
      store: store,
      key: 'tmdb:$lang:saga:$id',
      fetch: () => _getText('/saga', {'id': id}),
      parse: (text) => _results(_decode(text)),
      onFresh: (fresh) => _sagas.put(id, fresh),
      now: _now,
    ),
  );

  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) => _details(
    '${series ? 'tv' : 'movie'}:$tmdbId',
    () => keptAnswer(
      // Kept on the phone: a title opens with everything at once (where
      // to watch it changes, so the copy is refreshed every time).
      store: store,
      key: _movieKey(tmdbId, series),
      fetch: () => _movieText(tmdbId, series),
      parse: _parseMovie,
      onFresh: (fresh) =>
          _details.put('${series ? 'tv' : 'movie'}:$tmdbId', fresh),
      // One kept before sagas were told would hide that it's of one.
      whole: (text) => text.contains('"sagas"'),
      now: _now,
    ),
  );

  String _movieKey(int tmdbId, bool series) =>
      'tmdb:$lang:$region:${series ? 'tv' : 'movie'}:$tmdbId';

  Future<String> _movieText(int tmdbId, bool series) =>
      _getText(series ? '/tv' : '/movie', {'id': '$tmdbId', 'region': region});

  static MovieResult? _parseMovie(String text) {
    final m = _decode(text)['movie'];
    return m == null ? null : MovieResult.fromJson(m as Map<String, dynamic>);
  }

  @override
  Future<MovieResult?> movieNow(int tmdbId, {bool series = false}) async {
    final text = await _movieText(tmdbId, series);
    final movie = _parseMovie(text);
    // Its page opens with it too.
    unawaited(store?.write(_movieKey(tmdbId, series), text));
    _details.putIfKnown('${series ? 'tv' : 'movie'}:$tmdbId', movie);
    return movie;
  }

  @override
  Future<List<EpisodeInfo>> season(int tmdbId, int number) => _seasons(
    '$tmdbId:$number',
    () => keptAnswer(
      // Kept on the phone: a season opens at once the next time.
      store: store,
      key: 'tmdb:$lang:season:$tmdbId:$number',
      fetch: () => _getText('/season', {'id': '$tmdbId', 'n': '$number'}),
      parse: (text) => EpisodeInfo.listFromJson(_decode(text)['episodes']),
      onFresh: (fresh) => _seasons.put('$tmdbId:$number', fresh),
      now: _now,
    ),
  );

  @override
  Future<MovieResult?> byImdb(String imdbId) async =>
      _results(await _get('/find', {'id': imdbId})).firstOrNull;

  static List<MovieResult> _results(Map<String, dynamic> body) => [
    for (final r in body['results'] as List? ?? const [])
      MovieResult.fromJson(r as Map<String, dynamic>),
  ];

  /// One page of titles. With [keepAs] (its key in the memory) it's also
  /// kept on the phone, see [store].
  Future<ResultPage<MovieResult>> _page(
    String path,
    Map<String, String> params,
    int page, {
    String? keepAs,
    String? occasion,
    bool short = false,
    Duration? freshFor,
    bool again = false,
  }) {
    final query = {...params, 'limit': '30', if (page > 1) 'page': '$page'};
    ResultPage<MovieResult> parse(String text) {
      final body = _decode(text);
      // A backend that doesn't know festivities (or lengths) answers as if
      // none had been asked: nothing, rather than any film under "Navidad".
      if (body['occasion'] != occasion ||
          (body['length'] == 'short') != short) {
        return ResultPage(const [], page: page);
      }
      return _parsePage(body, page);
    }

    if (keepAs == null) return _getText(path, query).then(parse);
    // The app awake for hours: what was shown is on the screen still, so
    // it waits for today's (the copy, only if nobody answers).
    return keptAnswer(
      store: store,
      key: 'tmdb:$lang:$region:$keepAs',
      fetch: () => _getText(path, query),
      parse: parse,
      onFresh: (p) => _pages.put(keepAs, p),
      // One that came empty (the backend half asleep) isn't trusted.
      whole: (text) => !text.contains('"results":[]'),
      freshFor: freshFor,
      keepFor: again ? Duration.zero : const Duration(days: 3),
      now: _now,
    );
  }

  static ResultPage<MovieResult> _parsePage(
    Map<String, dynamic> body,
    int page,
  ) => ResultPage(
    _results(body),
    page: body['page'] as int? ?? page,
    totalPages: body['totalPages'] as int? ?? 1,
    total: (body['total'] as num?)?.toInt(),
    corrected: body['corrected'] as String?,
    soon: body['soon'] == true,
    people: [
      for (final p in body['people'] as List? ?? const [])
        PersonResult.fromJson(p as Map<String, dynamic>),
    ],
  );

  static Map<String, dynamic> _decode(String text) =>
      jsonDecode(text) as Map<String, dynamic>;

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> params,
  ) async => _decode(await _getText(path, params));

  Future<String> _getText(String path, Map<String, String> params) async {
    final uri = Uri.parse('$baseUrl$path')
        .replace(queryParameters: {...params, 'lang': lang});
    // A hiccup (TMDB busy, a function waking up) is asked once more before
    // the screen says it couldn't reach Sunny; no internet, or a request
    // that already waited its whole time, is said at once.
    for (var attempt = 0; ; attempt++) {
      try {
        return await _getOnce(uri);
      } on SearchFailed catch (e) {
        // 400 is a question that makes no sense, 404 one it doesn't know:
        // asking again won't help.
        if (attempt > 0 ||
            e.trouble != SearchTrouble.server ||
            e.reason == 'http 400' ||
            e.reason == 'http 404') {
          rethrow;
        }
        await Future<void>.delayed(retryPause);
      }
    }
  }

  /// How long a failed request waits before it's asked again.
  @visibleForTesting
  Duration retryPause = const Duration(milliseconds: 700);

  Future<String> _getOnce(Uri uri) async {
    final http.Response res;
    try {
      // Room for the first request after a while, which wakes the function
      // up; past it, the screen offers to try again.
      res = await _client.get(uri).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const SearchFailed('timeout', SearchTrouble.slow);
    } on Exception catch (e) {
      throw SearchFailed.network(e);
    }
    if (res.statusCode != 200) throw SearchFailed('http ${res.statusCode}');
    return utf8.decode(res.bodyBytes);
  }
}

class UnconfiguredMovieSearch implements MovieSearchService {
  const UnconfiguredMovieSearch();
  static Future<T> _no<T>() => Future.error(const SearchNotConfigured());
  @override
  Future<ResultPage<MovieResult>> search(
    String query, {
    bool? series,
    int page = 1,
  }) => _no();
  @override
  Future<ResultPage<MovieResult>> trending({bool? series, int page = 1}) =>
      _no();
  @override
  Future<ResultPage<MovieResult>> discover(
    String genre, {
    bool? series,
    int page = 1,
  }) => _no();
  @override
  Future<ResultPage<MovieResult>> browse(
    String query, {
    String? genre,
    bool? series,
    required MovieFilters filters,
    int page = 1,
  }) => _no();
  @override
  Future<List<Streamer>> streamers() async => const [];
  @override
  Future<ResultPage<PersonResult>> people(String query, {int page = 1}) =>
      _no();
  @override
  Future<PersonWorks?> person(int id) => _no();
  @override
  Future<MovieResult?> byImdb(String imdbId) => _no();
  @override
  Future<List<WatchProvider>> streaming(TitleRef title) async => const [];
  @override
  Future<TitleFacts> facts(TitleRef title) async =>
      (runtime: null, episodes: null);
  @override
  Future<List<MovieResult>> similar(int tmdbId, {bool series = false}) => _no();
  @override
  Future<List<MovieResult>> saga(String id) => _no();
  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) => _no();
  @override
  Future<List<EpisodeInfo>> season(int tmdbId, int number) => _no();
}

/// A tiny offline catalog so Sunny can be designed and tested before the
/// backend has its keys. Debug and web preview only: no posters (they'd
/// need the network), so the screens show their stand-ins.
class DemoMovieSearch implements MovieSearchService {
  const DemoMovieSearch();

  @override
  Future<MovieResult?> byImdb(String imdbId) async =>
      movies.where((m) => m.imdbId == imdbId).firstOrNull;

  /// What of the demo catalog goes with each time of the year.
  static const _festive = {
    Festivity.christmas: {771, 10719, 5255, 508965},
    Festivity.newYear: {62838, 313369},
    Festivity.valentine: {313369, 62838, 38},
    Festivity.halloween: {424139, 9479, 10439},
  };

  static const movies = [
    MovieResult(
      id: 438631,
      title: 'Dune',
      sagas: [_duneSaga],
      year: 2021,
      genres: ['cienciaFiccion', 'aventura'],
      rating: 78,
      runtime: 155,
      directors: ['Denis Villeneuve'],
      imdbId: 'tt1160419',
      imdbRating: 8.0,
      tagline: 'Más allá del miedo, el destino espera.',
      watch: WatchOptions(
        region: 'CL',
        stream: [WatchProvider(name: 'Max')],
        rent: [
          WatchProvider(name: 'Apple TV'),
          WatchProvider(name: 'Google Play'),
        ],
      ),
      summary:
          'Paul Atreides, un joven brillante, debe viajar al planeta más '
          'peligroso del universo para asegurar el futuro de su pueblo.',
      cast: [
        CastMember(name: 'Timothée Chalamet', character: 'Paul Atreides'),
        CastMember(name: 'Zendaya', character: 'Chani'),
        CastMember(name: 'Rebecca Ferguson', character: 'Jessica'),
      ],
    ),
    MovieResult(
      id: 129,
      title: 'El viaje de Chihiro',
      originalTitle: '千と千尋の神隠し',
      year: 2001,
      genres: ['animacion', 'familia', 'fantasia'],
      rating: 85,
      runtime: 125,
      directors: ['Hayao Miyazaki'],
      imdbId: 'tt0245429',
      imdbRating: 8.6,
      summary:
          'Chihiro, de diez años, queda atrapada en un mundo de espíritus y '
          'debe trabajar en una casa de baños para salvar a sus padres.',
      cast: [
        CastMember(name: 'Rumi Hiiragi', character: 'Chihiro'),
        CastMember(name: 'Miyu Irino', character: 'Haku'),
      ],
    ),
    MovieResult(
      id: 157336,
      title: 'Interestelar',
      originalTitle: 'Interstellar',
      year: 2014,
      genres: ['aventura', 'drama', 'cienciaFiccion'],
      rating: 84,
      runtime: 169,
      directors: ['Christopher Nolan'],
      imdbId: 'tt0816692',
      imdbRating: 8.7,
      summary:
          'Un grupo de exploradores cruza un agujero de gusano en busca de un '
          'nuevo hogar para la humanidad.',
    ),
    MovieResult(
      id: 496243,
      title: 'Parásitos',
      originalTitle: '기생충',
      year: 2019,
      genres: ['comedia', 'suspenso', 'drama'],
      rating: 85,
      runtime: 133,
      directors: ['Bong Joon-ho'],
      imdbId: 'tt6751668',
      imdbRating: 8.5,
      summary:
          'La familia Kim, toda sin trabajo, se infiltra poco a poco en la '
          'vida de los adinerados Park.',
    ),
    MovieResult(
      id: 545611,
      title: 'Todo en todas partes al mismo tiempo',
      originalTitle: 'Everything Everywhere All at Once',
      year: 2022,
      genres: ['accion', 'aventura', 'cienciaFiccion'],
      rating: 78,
      runtime: 139,
      directors: ['Daniel Kwan', 'Daniel Scheinert'],
      imdbId: 'tt6710474',
      imdbRating: 7.8,
      summary:
          'Una inmigrante agobiada por sus impuestos descubre que puede vivir '
          'las vidas de todas sus versiones en el multiverso.',
    ),
    MovieResult(
      id: 324857,
      title: 'Spider-Man: Un nuevo universo',
      originalTitle: 'Spider-Man: Into the Spider-Verse',
      year: 2018,
      genres: ['animacion', 'accion', 'aventura'],
      rating: 84,
      runtime: 117,
      directors: ['Bob Persichetti', 'Peter Ramsey', 'Rodney Rothman'],
      imdbId: 'tt4633694',
      imdbRating: 8.4,
      summary: 'Miles Morales se convierte en el Spider-Man de su realidad.',
    ),
    MovieResult(
      id: 76341,
      title: 'Mad Max: Furia en el camino',
      originalTitle: 'Mad Max: Fury Road',
      year: 2015,
      genres: ['accion', 'aventura', 'cienciaFiccion'],
      rating: 76,
      runtime: 120,
      directors: ['George Miller'],
      imdbId: 'tt1392190',
      imdbRating: 8.1,
      summary:
          'En un desierto sin ley, Furiosa huye con las esposas de un tirano.',
    ),
    MovieResult(
      id: 313369,
      title: 'La La Land',
      year: 2016,
      genres: ['comedia', 'drama', 'romance', 'musica'],
      rating: 79,
      runtime: 128,
      directors: ['Damien Chazelle'],
      imdbId: 'tt3783958',
      imdbRating: 8.0,
      summary: 'Una actriz y un pianista de jazz se enamoran en Los Ángeles.',
    ),
    MovieResult(
      id: 1396,
      isSeries: true,
      title: 'Breaking Bad',
      year: 2008,
      genres: ['drama', 'crimen'],
      rating: 89,
      runtime: 47,
      seasons: 5,
      episodes: 62,
      seasonList: [
        SeasonInfo(number: 1, name: 'Temporada 1', episodes: 7),
        SeasonInfo(number: 2, name: 'Temporada 2', episodes: 13),
        SeasonInfo(number: 3, name: 'Temporada 3', episodes: 13),
        SeasonInfo(number: 4, name: 'Temporada 4', episodes: 13),
        SeasonInfo(number: 5, name: 'Temporada 5', episodes: 16),
      ],
      directors: ['Vince Gilligan'],
      imdbId: 'tt0903747',
      imdbRating: 9.5,
      summary:
          'Un profesor de química con cáncer empieza a fabricar metanfetamina.',
    ),
    MovieResult(
      id: 1399,
      isSeries: true,
      title: 'Avatar: La leyenda de Aang',
      originalTitle: 'Avatar: The Last Airbender',
      year: 2005,
      genres: ['animacion', 'accion', 'aventura', 'fantasia'],
      rating: 88,
      runtime: 23,
      seasons: 3,
      episodes: 61,
      directors: ['Michael Dante DiMartino', 'Bryan Konietzko'],
      imdbId: 'tt0417299',
      imdbRating: 9.3,
      summary:
          'Aang, el último maestro aire, debe dominar los cuatro elementos.',
    ),
    MovieResult(
      id: 771,
      title: 'Mi pobre angelito',
      originalTitle: 'Home Alone',
      year: 1990,
      genres: ['comedia', 'familia'],
      rating: 74,
      runtime: 103,
      directors: ['Chris Columbus'],
    ),
    MovieResult(
      id: 10719,
      title: 'Elf: El duende',
      originalTitle: 'Elf',
      year: 2003,
      genres: ['comedia', 'familia', 'fantasia'],
      rating: 66,
      runtime: 97,
      directors: ['Jon Favreau'],
    ),
    MovieResult(
      id: 5255,
      title: 'El expreso polar',
      originalTitle: 'The Polar Express',
      year: 2004,
      genres: ['animacion', 'aventura', 'familia'],
      rating: 67,
      runtime: 100,
      directors: ['Robert Zemeckis'],
    ),
    MovieResult(
      id: 508965,
      title: 'Klaus',
      originalTitle: 'Klaus',
      year: 2019,
      genres: ['animacion', 'comedia', 'familia'],
      rating: 82,
      runtime: 96,
      directors: ['Sergio Pablos'],
    ),
    MovieResult(
      id: 62838,
      title: 'Año nuevo',
      originalTitle: "New Year's Eve",
      year: 2011,
      genres: ['comedia', 'romance'],
      rating: 58,
      runtime: 118,
      directors: ['Garry Marshall'],
    ),
    MovieResult(
      id: 38,
      title: 'Eterno resplandor de una mente sin recuerdos',
      originalTitle: 'Eternal Sunshine of the Spotless Mind',
      year: 2004,
      genres: ['cienciaFiccion', 'drama', 'romance'],
      rating: 81,
      runtime: 108,
      directors: ['Michel Gondry'],
    ),
    MovieResult(
      id: 424139,
      title: 'Halloween',
      originalTitle: 'Halloween',
      year: 2018,
      genres: ['terror', 'suspenso'],
      rating: 65,
      runtime: 106,
      directors: ['David Gordon Green'],
    ),
    MovieResult(
      id: 9479,
      title: 'El extraño mundo de Jack',
      originalTitle: 'The Nightmare Before Christmas',
      year: 1993,
      genres: ['animacion', 'familia', 'fantasia'],
      rating: 78,
      runtime: 76,
      directors: ['Henry Selick'],
    ),
    MovieResult(
      id: 10439,
      title: 'Abracadabra',
      originalTitle: 'Hocus Pocus',
      year: 1993,
      genres: ['fantasia', 'comedia', 'familia'],
      rating: 71,
      runtime: 96,
      directors: ['Kenny Ortega'],
    ),
  ];

  /// The demo catalog has one page; its 'later pages' are empty.
  static ResultPage<MovieResult> _one(Iterable<MovieResult> all, int page) =>
      ResultPage(page == 1 ? all.toList() : const []);

  @override
  Future<ResultPage<MovieResult>> search(
    String query, {
    bool? series,
    int page = 1,
  }) async {
    final q = query.toLowerCase().trim();
    final found = _one([
      for (final m in movies)
        if (series == null || m.isSeries == series)
          if (m.title.toLowerCase().contains(q) ||
              (m.originalTitle?.toLowerCase().contains(q) ?? false) ||
              m.directors.any((d) => d.toLowerCase().contains(q)))
            m,
    ], page);
    if (series != null || page > 1) return found;
    return ResultPage(
      found.items,
      people: [
        for (final p in _everyone)
          if (p.name.toLowerCase().contains(q)) p,
      ],
    );
  }

  @override
  Future<ResultPage<MovieResult>> trending({
    bool? series,
    int page = 1,
  }) async => _one([
    for (final m in movies)
      if (series == null || m.isSeries == series) m,
  ], page);

  @override
  Future<ResultPage<MovieResult>> discover(
    String genre, {
    bool? series,
    int page = 1,
  }) async => _one([
    for (final m in movies)
      if (series == null || m.isSeries == series)
        if (m.genres.contains(genre)) m,
  ], page);

  @override
  Future<ResultPage<MovieResult>> browse(
    String query, {
    String? genre,
    bool? series,
    required MovieFilters filters,
    int page = 1,
  }) async {
    final q = query.trim().toLowerCase();
    final now = DateTime.now().year;
    final festive = filters.festivity;
    final rest = filters.copyWith(clearFestivity: true);
    final found = [
      for (final m in movies)
        if (series == null || m.isSeries == series)
          if (genre == null || m.genres.contains(genre))
            if (q.isEmpty || m.title.toLowerCase().contains(q))
              if (festive == null || _festive[festive]!.contains(m.id))
                if (rest.admits(m, now)) m,
    ];
    int by(int? Function(MovieResult) f, MovieResult a, MovieResult b) =>
        (f(b) ?? -1).compareTo(f(a) ?? -1);
    switch (filters.sort) {
      case GameSort.rating:
        found.sort((a, b) => by((m) => m.rating, a, b));
      case GameSort.newest:
        found.sort((a, b) => by((m) => m.year, a, b));
      default:
    }
    return _one(found, page);
  }

  @override
  Future<List<Streamer>> streamers() async => const [
    Streamer(id: 8, name: 'Netflix'),
    Streamer(id: 119, name: 'Prime Video'),
    Streamer(id: 337, name: 'Disney Plus'),
    Streamer(id: 1899, name: 'Max'),
    Streamer(id: 350, name: 'Apple TV+'),
  ];

  /// Everyone the catalog names, an id each (from their name).
  static List<PersonResult> get _everyone {
    final names = <String, String>{};
    for (final m in movies) {
      for (final d in m.directors) {
        names.putIfAbsent(d, () => 'directing');
      }
      for (final c in m.cast) {
        names.putIfAbsent(c.name, () => 'acting');
      }
    }
    return [
      for (final MapEntry(key: name, value: dept) in names.entries)
        PersonResult(
          id: _idOf(name),
          name: name,
          department: dept,
          knownFor: [for (final m in _worksOf(name)) m.title].take(3).toList(),
        ),
    ];
  }

  static List<MovieResult> _worksOf(String name) => [
    for (final m in movies)
      if (m.directors.contains(name) || m.cast.any((c) => c.name == name))
        MovieResult(
          id: m.id,
          title: m.title,
          isSeries: m.isSeries,
          year: m.year,
          genres: m.genres,
          rating: m.rating,
          summary: m.summary,
          role: m.directors.contains(name)
              ? 'Director'
              : m.cast.firstWhere((c) => c.name == name).character,
        ),
  ];

  @override
  Future<ResultPage<PersonResult>> people(String query, {int page = 1}) async {
    final q = query.toLowerCase().trim();
    return ResultPage(
      page == 1
          ? [
              for (final p in _everyone)
                if (p.name.toLowerCase().contains(q)) p,
            ]
          : const [],
    );
  }

  @override
  Future<PersonWorks?> person(int id) async {
    final p = _everyone.where((p) => p.id == id).firstOrNull;
    return p == null ? null : PersonWorks(person: p, works: _worksOf(p.name));
  }

  @override
  Future<List<WatchProvider>> streaming(TitleRef title) async =>
      _find(title.id, title.series)?.watch?.stream ?? const [];

  @override
  Future<TitleFacts> facts(TitleRef title) async {
    final m = _find(title.id, title.series);
    return (runtime: m?.runtime, episodes: m?.episodes);
  }

  static MovieResult? _find(int id, bool series) => [
    ...movies,
    ..._dune,
  ].where((m) => m.id == id && m.isSeries == series).firstOrNull;

  /// The rest of the demo's one saga: seen from its first movie's page.
  static const _dune = [
    MovieResult(
      id: 693134,
      title: 'Dune: Parte dos',
      year: 2024,
      genres: ['cienciaFiccion', 'aventura'],
      rating: 82,
      runtime: 167,
      directors: ['Denis Villeneuve'],
      sagas: [_duneSaga],
    ),
    MovieResult(
      id: 1170608,
      title: 'Dune: Parte tres',
      year: 2026,
      genres: ['cienciaFiccion', 'aventura'],
      directors: ['Denis Villeneuve'],
      sagas: [_duneSaga],
    ),
  ];
  static const _duneSaga = MovieSaga(id: '726871', name: 'Saga Dune');

  @override
  Future<List<MovieResult>> saga(String id) async =>
      id == _duneSaga.id ? [movies.first, ..._dune] : const [];

  @override
  Future<List<MovieResult>> similar(int tmdbId, {bool series = false}) async {
    final me = _find(tmdbId, series);
    if (me == null) return const [];
    return [
      for (final m in movies)
        if (m != me && m.genres.any(me.genres.contains)) m,
    ];
  }

  static int _idOf(String name) => name.hashCode & 0x7fffffff;

  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) async {
    final m = _find(tmdbId, series);
    return m?.withPeople(
      makers: [for (final d in m.directors) CastMember(id: _idOf(d), name: d)],
      cast: [
        for (final c in m.cast)
          CastMember(id: _idOf(c.name), name: c.name, character: c.character),
      ],
    );
  }

  /// A season's episodes, numbered; the first ones of Breaking Bad named.
  @override
  Future<List<EpisodeInfo>> season(int tmdbId, int number) async {
    final s = _find(
      tmdbId,
      true,
    )?.seasonList.where((x) => x.number == number).firstOrNull;
    if (s == null) return const [];
    const named = {1: 'Piloto', 2: 'El gato está en la bolsa'};
    const told = {
      1: 'Un profesor de química recibe un diagnóstico que lo cambia todo.',
      2: 'Walt y Jesse deben deshacerse de lo que dejó la primera noche.',
    };
    return [
      for (var e = 1; e <= s.episodes; e++)
        EpisodeInfo(
          number: e,
          name: number == 1 ? named[e] ?? 'Episodio $e' : 'Episodio $e',
          runtime: 47,
          overview: number == 1 ? told[e] : null,
        ),
    ];
  }
}
