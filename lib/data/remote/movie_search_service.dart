import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/sunny/movie_result.dart';
import 'game_search_service.dart' show SearchFailed, SearchNotConfigured;

export 'game_search_service.dart' show SearchFailed, SearchNotConfigured;

/// Finds movies and series in TMDB, through Constelar's backend
/// (functions/src/tmdb.ts).
abstract interface class MovieSearchService {
  /// Movies and series together; only series ([series] true) or only
  /// movies (false) when asked, so a narrowed search still fills the grid.
  Future<List<MovieResult>> search(String query, {bool? series});

  /// This week's movies and series (or only one kind), for the screen
  /// before typing.
  Future<List<MovieResult>> trending({bool? series});

  /// TMDB's recommendations for [tmdbId] (a series' when [series]). Asked
  /// once per title.
  Future<List<MovieResult>> similar(int tmdbId, {bool series = false});

  /// One movie (or series) with everything TMDB knows, and IMDb's rating.
  /// Asked once per title while the app runs.
  Future<MovieResult?> movie(int tmdbId, {bool series = false});
}

/// Remembers answers for as long as the app runs, sharing one request
/// between callers asking at once. A failure is forgotten, so it can be
/// retried.
class _Memo<K, V> {
  final _map = <K, Future<V>>{};

  Future<V> call(K key, Future<V> Function() ask) => _map.putIfAbsent(key, () {
    final f = ask();
    f.then<void>(
      (_) {},
      onError: (Object _) {
        _map.remove(key);
      },
    );
    return f;
  });
}

class HttpMovieSearch implements MovieSearchService {
  HttpMovieSearch(
    this.baseUrl, {
    required this.lang,
    this.region = 'CL',
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// e.g. `https://us-central1-PROJECT.cloudfunctions.net/tmdb`
  final String baseUrl;

  /// The app's language (es, en, ja): titles and summaries come in it.
  final String lang;

  /// The phone's country (CL, MX...): where to watch is asked for it.
  final String region;
  final http.Client _client;

  final _similar = _Memo<String, List<MovieResult>>();
  final _details = _Memo<String, MovieResult?>();

  /// Searches already made, while the app runs: going back to one (or
  /// switching the kind back) is instant.
  final _searches = _Memo<String, List<MovieResult>>();

  static String? _type(bool? series) =>
      series == null ? null : (series ? 'tv' : 'movie');

  @override
  Future<List<MovieResult>> search(String query, {bool? series}) {
    final q = query.replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();
    final type = _type(series);
    return _searches(
      's:${type ?? 'all'}:$q',
      () => _list('/search', {'q': q, 'limit': '30', 'type': ?type}),
    );
  }

  @override
  Future<List<MovieResult>> trending({bool? series}) {
    final type = _type(series);
    return _searches(
      't:${type ?? 'all'}',
      () => _list('/trending', {'limit': '18', 'type': ?type}),
    );
  }

  @override
  Future<List<MovieResult>> similar(int tmdbId, {bool series = false}) =>
      _similar(
        '${series ? 'tv' : 'movie'}:$tmdbId',
        () => _list('/similar', {
          'id': '$tmdbId',
          'limit': '12',
          if (series) 'type': 'tv',
        }),
      );

  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) => _details(
    '${series ? 'tv' : 'movie'}:$tmdbId',
    () async {
      final body = await _get(series ? '/tv' : '/movie', {
        'id': '$tmdbId',
        'region': region,
      });
      final m = body['movie'];
      return m == null ? null : MovieResult.fromJson(m as Map<String, dynamic>);
    },
  );

  Future<List<MovieResult>> _list(
    String path,
    Map<String, String> params,
  ) async {
    final body = await _get(path, params);
    return [
      for (final r in body['results'] as List)
        MovieResult.fromJson(r as Map<String, dynamic>),
    ];
  }

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> params,
  ) async {
    final uri = Uri.parse('$baseUrl$path')
        .replace(queryParameters: {...params, 'lang': lang});
    final http.Response res;
    try {
      // Generous: the first request after a while wakes the function up.
      res = await _client.get(uri).timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const SearchFailed('timeout');
    } on Exception catch (e) {
      throw SearchFailed('network: $e');
    }
    if (res.statusCode != 200) throw SearchFailed('http ${res.statusCode}');
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }
}

class UnconfiguredMovieSearch implements MovieSearchService {
  const UnconfiguredMovieSearch();
  @override
  Future<List<MovieResult>> search(String query, {bool? series}) =>
      Future.error(const SearchNotConfigured());
  @override
  Future<List<MovieResult>> trending({bool? series}) =>
      Future.error(const SearchNotConfigured());
  @override
  Future<List<MovieResult>> similar(int tmdbId, {bool series = false}) =>
      Future.error(const SearchNotConfigured());
  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) =>
      Future.error(const SearchNotConfigured());
}

/// A tiny offline catalog so Sunny can be designed and tested before the
/// backend has its keys. Debug and web preview only: no posters (they'd
/// need the network), so the screens show their stand-ins.
class DemoMovieSearch implements MovieSearchService {
  const DemoMovieSearch();

  static const movies = [
    MovieResult(
      id: 438631,
      title: 'Dune',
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
  ];

  @override
  Future<List<MovieResult>> search(String query, {bool? series}) async {
    final q = query.toLowerCase();
    return [
      for (final m in movies)
        if (series == null || m.isSeries == series)
          if (m.title.toLowerCase().contains(q) ||
              (m.originalTitle?.toLowerCase().contains(q) ?? false) ||
              m.directors.any((d) => d.toLowerCase().contains(q)))
            m,
    ];
  }

  @override
  Future<List<MovieResult>> trending({bool? series}) async => [
    for (final m in movies)
      if (series == null || m.isSeries == series) m,
  ];

  static MovieResult? _find(int id, bool series) =>
      movies.where((m) => m.id == id && m.isSeries == series).firstOrNull;

  @override
  Future<List<MovieResult>> similar(int tmdbId, {bool series = false}) async {
    final me = _find(tmdbId, series);
    if (me == null) return const [];
    return [
      for (final m in movies)
        if (m != me && m.genres.any(me.genres.contains)) m,
    ];
  }

  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) async =>
      _find(tmdbId, series);
}
