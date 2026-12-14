import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/entities/game_result.dart';
import '../../domain/sunny/movie_result.dart';
import '../local/page_store.dart';

/// The bridge between the two skies: the movies and series made from a
/// game, and the games a movie or series comes from. The backend matches
/// them strictly (TMDB must call the title "based on video game", and the
/// names must truly match), so an empty list is a common, honest answer.
abstract interface class AdaptationService {
  /// What Sunny has made from a game: [names] is its name, then its
  /// franchises and series.
  Future<List<MovieResult>> adaptationsOf(List<String> names);

  /// The games behind a movie or series: [names] its titles, [year] when
  /// it came out (an original comes first).
  Future<List<GameResult>> originalsOf(List<String> names, {int? year});
}

/// Through the two proxies; each answer is kept on the phone a week, and
/// for as long as the app runs.
class HttpAdaptations implements AdaptationService {
  HttpAdaptations({
    required this.tmdbUrl,
    required this.igdbUrl,
    this.lang = 'es',
    this.store,
    DateTime Function()? now,
    http.Client? client,
  }) : _client = client ?? http.Client(),
       _now = now ?? DateTime.now;

  /// Either may be empty: that side has nothing to tell.
  final String tmdbUrl;
  final String igdbUrl;
  final String lang;
  final PageStore? store;
  final DateTime Function() _now;
  final http.Client _client;

  final _asked = <String, Future<Object>>{};

  @override
  Future<List<MovieResult>> adaptationsOf(List<String> names) async {
    final clean = _clean(names);
    if (tmdbUrl.isEmpty || clean.isEmpty) return const [];
    final params = {'names': clean.join('|'), 'lang': lang};
    return await _once(
      'tmdb:adapt:$lang:${params['names']}',
      () => keptAnswer(
        store: store,
        key: 'tmdb:adapt:$lang:${params['names']}',
        fetch: () => _getText(tmdbUrl, '/adaptations', params),
        parse: (text) => [
          for (final r in (jsonDecode(text) as Map)['results'] as List)
            MovieResult.fromJson(r as Map<String, dynamic>),
        ],
        keepFor: const Duration(days: 7),
        now: _now,
      ),
    );
  }

  @override
  Future<List<GameResult>> originalsOf(List<String> names, {int? year}) async {
    final clean = _clean(names);
    if (igdbUrl.isEmpty || clean.isEmpty) return const [];
    final params = {'names': clean.join('|'), 'year': ?year?.toString()};
    final key = 'igdb:originals:${year ?? '-'}:${params['names']}';
    return await _once(
      key,
      () => keptAnswer(
        store: store,
        key: key,
        fetch: () => _getText(igdbUrl, '/originals', params),
        parse: (text) => [
          for (final r in (jsonDecode(text) as Map)['results'] as List)
            GameResult.fromJson(r as Map<String, dynamic>),
        ],
        keepFor: const Duration(days: 7),
        now: _now,
      ),
    );
  }

  /// One request per question while the app runs; a failure is forgotten.
  Future<T> _once<T extends Object>(String key, Future<T> Function() ask) {
    final known = _asked[key];
    if (known != null) return known.then((v) => v as T);
    final f = ask();
    _asked[key] = f;
    f.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_asked[key], f)) _asked.remove(key);
      },
    );
    return f;
  }

  static List<String> _clean(List<String> names) {
    final out = <String>[];
    for (final n in names) {
      final t = n.replaceAll(RegExp(r'[\s|]+'), ' ').trim();
      if (t.isNotEmpty && !out.any((o) => o.toLowerCase() == t.toLowerCase())) {
        out.add(t);
      }
    }
    return out.take(6).toList();
  }

  Future<String> _getText(
    String base,
    String path,
    Map<String, String> params,
  ) async {
    final uri = Uri.parse('$base$path').replace(queryParameters: params);
    // Generous: the first request after a while wakes the function up.
    final res = await _client.get(uri).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw http.ClientException('http ${res.statusCode}', uri);
    }
    return utf8.decode(res.bodyBytes);
  }
}

/// Without the backend: nothing to bridge, quietly.
class NoAdaptations implements AdaptationService {
  const NoAdaptations();
  @override
  Future<List<MovieResult>> adaptationsOf(List<String> names) async => const [];
  @override
  Future<List<GameResult>> originalsOf(List<String> names, {int? year}) async =>
      const [];
}

/// The demo catalog's one true pair: Resident Evil, the game and the
/// movies. Debug and web preview only.
class DemoAdaptations implements AdaptationService {
  const DemoAdaptations();

  static const movies = [
    MovieResult(
      id: 1576,
      title: 'Resident Evil',
      year: 2002,
      genres: ['terror', 'accion', 'cienciaFiccion'],
      rating: 66,
      basedOnGame: true,
    ),
    MovieResult(
      id: 460458,
      title: 'Resident Evil: Bienvenidos a Raccoon City',
      originalTitle: 'Resident Evil: Welcome to Raccoon City',
      year: 2021,
      genres: ['terror', 'accion'],
      rating: 58,
      basedOnGame: true,
    ),
  ];

  static const games = [
    GameResult(
      id: 132181,
      name: 'Resident Evil 4',
      year: 2023,
      genres: ['Terror', 'Acción'],
      platforms: ['PC', 'PlayStation 5'],
      rating: 90,
    ),
  ];

  static bool _resident(List<String> names) =>
      names.any((n) => n.toLowerCase().startsWith('resident evil'));

  @override
  Future<List<MovieResult>> adaptationsOf(List<String> names) async =>
      _resident(names) ? movies : const [];

  @override
  Future<List<GameResult>> originalsOf(List<String> names, {int? year}) async =>
      _resident(names) ? games : const [];
}
