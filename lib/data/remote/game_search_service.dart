import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/entities/game_result.dart';

/// Finds games in IGDB, through Constelar's backend (functions/src/index.ts).
abstract interface class GameSearchService {
  Future<List<GameResult>> search(String query);

  /// Well-rated games from the last year, for the screen before typing.
  Future<List<GameResult>> trending();
}

/// The search isn't connected (no backend URL in this build).
class SearchNotConfigured implements Exception {
  const SearchNotConfigured();
}

/// The backend couldn't answer (offline, IGDB down, rate limited).
class SearchFailed implements Exception {
  const SearchFailed(this.reason);
  final String reason;
  @override
  String toString() => 'SearchFailed($reason)';
}

class HttpGameSearch implements GameSearchService {
  HttpGameSearch(this.baseUrl, {http.Client? client}) : _client = client ?? http.Client();

  /// e.g. `https://us-central1-PROJECT.cloudfunctions.net/igdb`
  final String baseUrl;
  final http.Client _client;

  @override
  Future<List<GameResult>> search(String query) => _list('/search', {'q': query, 'limit': '24'});

  @override
  Future<List<GameResult>> trending() => _list('/trending', {'limit': '18'});

  Future<List<GameResult>> _list(String path, Map<String, String> params) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: params);
    final http.Response res;
    try {
      res = await _client.get(uri).timeout(const Duration(seconds: 12));
    } on TimeoutException {
      throw const SearchFailed('timeout');
    } on Exception catch (e) {
      throw SearchFailed('network: $e');
    }
    if (res.statusCode != 200) throw SearchFailed('http ${res.statusCode}');
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return [for (final r in body['results'] as List) GameResult.fromJson(r as Map<String, dynamic>)];
  }
}

class UnconfiguredGameSearch implements GameSearchService {
  const UnconfiguredGameSearch();
  @override
  Future<List<GameResult>> search(String query) => Future.error(const SearchNotConfigured());
  @override
  Future<List<GameResult>> trending() => Future.error(const SearchNotConfigured());
}

/// A tiny offline catalog so the search screen can be designed and tested
/// before the backend exists. Debug and web preview only.
class DemoGameSearch implements GameSearchService {
  const DemoGameSearch();

  static const _games = [
    GameResult(id: 14593, name: 'Hollow Knight', year: 2017, genres: ['Metroidvania', 'Acción', 'Indie'], platforms: ['PC', 'Switch', 'PlayStation 4', 'Xbox One'], rating: 90, summary: 'Bajo la ciudad caída de Hallownest yace un reino de insectos y héroes.'),
    GameResult(id: 119133, name: 'Elden Ring', year: 2022, genres: ['Soulslike', 'Mundo abierto', 'RPG'], platforms: ['PC', 'PlayStation 5', 'PlayStation 4', 'Xbox Series'], rating: 95, summary: 'Levántate, Sinluz, y que la gracia guíe tus pasos.'),
    GameResult(id: 26226, name: 'Celeste', year: 2018, genres: ['Plataformas', 'Indie'], platforms: ['PC', 'Switch'], rating: 92),
    GameResult(id: 113112, name: 'Hades', year: 2020, genres: ['Roguelike', 'Acción', 'Indie'], platforms: ['PC', 'Switch'], rating: 93),
    GameResult(id: 11133, name: 'Outer Wilds', year: 2019, genres: ['Aventura', 'Puzzle'], platforms: ['PC', 'PlayStation 4'], rating: 91),
    GameResult(id: 1942, name: 'The Witcher 3: Wild Hunt', year: 2015, genres: ['Mundo abierto', 'RPG'], platforms: ['PC', 'PlayStation 4', 'Switch'], rating: 92),
    GameResult(id: 7346, name: 'The Legend of Zelda: Breath of the Wild', year: 2017, genres: ['Mundo abierto', 'Aventura'], platforms: ['Switch'], rating: 96),
    GameResult(id: 18866, name: 'Silksong', year: 2025, genres: ['Metroidvania', 'Indie'], platforms: ['PC', 'Switch 2', 'Switch'], rating: 91),
    GameResult(id: 132181, name: 'Resident Evil 4', year: 2023, genres: ['Terror', 'Acción'], platforms: ['PC', 'PlayStation 5'], rating: 90),
  ];

  @override
  Future<List<GameResult>> search(String query) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final q = query.toLowerCase();
    return [for (final g in _games) if (g.name.toLowerCase().contains(q)) g];
  }

  @override
  Future<List<GameResult>> trending() async => _games.take(6).toList();
}
