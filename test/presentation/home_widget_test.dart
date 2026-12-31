import 'dart:async';
import 'dart:io';

import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/racha.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/l10n/app_localizations.dart';
import 'package:constelar/presentation/state/home_widget_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../helpers/memory_store.dart';

void main() {
  final day = DateTime(2026, 12, 15);
  final es = lookupAppLocalizations(const Locale('es'));
  final shogun = Movie(
    id: 'tv:1',
    title: 'Shōgun',
    status: MovieStatus.viendo,
    addedAt: day,
    updatedAt: day,
    isSeries: true,
    episodes: 10,
    episodesSeen: 5,
  );
  final hades = Game(
    id: 'h',
    title: 'Hades',
    status: GameStatus.jugando,
    addedAt: day,
    updatedAt: day,
    hours: 3,
  );
  Racha racha(int length, {required bool today}) => Racha(
    length: length,
    best: length,
    start: length == 0 ? null : day,
    today: today,
  );

  test('the widget is told the streak, its words and the series', () {
    final d = homeWidgetData(
      racha: racha(12, today: true),
      kindling: (world: hades, series: shogun),
      today: day,
      l: es,
      south: true,
      poster: '/covers/shogun.jpg',
    );
    expect(d['length'], 12);
    expect(d['lastLit'], '2026-12-15');
    final t = d['t']! as Map;
    expect(t['epOf'], '{s} de {t} episodios');
    expect(t['hours'], '{h}\u00a0h');
    expect(t['day1'], 'día de racha');
    expect((t['phases']! as List).length, 8);
    expect(d['row'], {
      'kind': 'ep',
      'id': 'tv:1',
      'title': 'Shōgun',
      'seen': 5,
      'total': 10,
      'poster': '/covers/shogun.jpg',
      'route': '/pelicula/tv:1',
    });
  });

  test('its cover is the row\'s own', () {
    final bare = Movie(
      id: 'tv:2',
      title: 'Sin póster',
      isSeries: true,
      status: MovieStatus.viendo,
      addedAt: day,
      updatedAt: day,
    );
    final world = hades.copyWith(coverUrl: 'https://x/hades.jpg');
    expect(widgetCover((world: world, series: bare)), isNull);
    expect(widgetCover((world: world, series: null)), 'https://x/hades.jpg');
  });

  test('not lit yet: lit last yesterday; no series: the world', () {
    final d = homeWidgetData(
      racha: racha(4, today: false),
      kindling: (world: hades, series: null),
      today: day,
      l: es,
      south: false,
    );
    expect(d['lastLit'], '2026-12-14');
    // The Monday after a day of 23 hours (Chile's clocks change on the 6th).
    final monday = homeWidgetData(
      racha: racha(4, today: false),
      kindling: (world: hades, series: null),
      today: DateTime(2026, 9, 7),
      l: es,
      south: false,
    );
    expect(monday['lastLit'], '2026-09-06');
    expect((d['row']! as Map)['kind'], 'hour');
    expect((d['row']! as Map)['route'], '/juego/h');
    final none = homeWidgetData(
      racha: racha(0, today: false),
      kindling: (world: null, series: null),
      today: day,
      l: es,
      south: false,
    );
    expect(none['lastLit'], isNull);
    expect(none['row'], isNull);
  });

  test('+1s tapped on the widget count the day they were tapped', () async {
    final store = MemoryStore(
      movies: MemoryMovieRepository([shogun]),
      games: MemoryGameRepository([hades]),
    );
    final c = ProviderContainer(overrides: store.overrides);
    addTearDown(c.dispose);
    final tapped = DateTime(2026, 12, 14, 23, 40);
    await HomeWidget.applySteps(c, [
      {'kind': 'ep', 'id': 'tv:1', 'at': tapped.millisecondsSinceEpoch},
      {'kind': 'ep', 'id': 'tv:1', 'at': tapped.millisecondsSinceEpoch},
      // A broken one doesn't take the rest with it.
      {'kind': 'hour', 'id': 'h', 'at': null},
      {'kind': 'hour', 'id': 'h', 'at': tapped.millisecondsSinceEpoch},
      {'kind': 'ep', 'id': 'gone', 'at': tapped.millisecondsSinceEpoch},
    ]);
    final m = (await store.movies.watchAll().first).single;
    expect(m.episodesSeen, 7);
    expect(m.updatedAt, tapped);
    final g = await store.games.watch('h').first;
    expect(g!.hours, 4);
    expect(g.updatedAt, tapped);
  });

  group("the widget's cover", () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('constelar-widget'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('fetched once and kept, only the one shown', () async {
      var asked = 0;
      Future<http.Response> get(Uri url) async {
        asked++;
        return http.Response.bytes([1, 2, 3], 200);
      }

      final a = await keptPoster('https://i/w342/a.jpg', dir, get);
      expect(File(a!).readAsBytesSync(), [1, 2, 3]);
      expect(await keptPoster('https://i/w342/a.jpg', dir, get), a);
      expect(asked, 1);
      final b = await keptPoster('https://i/w342/b.jpg', dir, get);
      expect(dir.listSync().single.uri, File(b!).uri);
    });

    test('one that never comes is not waited for', () async {
      final got = await keptPoster(
        'https://i/w342/a.jpg',
        dir,
        (_) => Completer<http.Response>().future,
        wait: const Duration(milliseconds: 20),
      );
      expect(got, isNull);
      expect(dir.listSync(), isEmpty);
    });
  });
}
