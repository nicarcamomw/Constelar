import 'dart:math' as math;

import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sky/sky_map.dart';
import 'package:constelar/domain/sky/sky_theme.dart';
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime(2026, 11, 1);

Game world(
  String title,
  GameStatus status, {
  List<String> genres = const [],
  int day = 0,
  double hours = 0,
}) => Game(
  id: title,
  title: title,
  status: status,
  genres: genres,
  hours: hours,
  addedAt: t0.add(Duration(days: day)),
  updatedAt: t0.add(Duration(days: day)),
);

void main() {
  final library = [
    world(
      'Hollow Knight',
      GameStatus.completo,
      genres: ['Metroidvania', 'Indie'],
      hours: 60,
    ),
    world(
      'Celeste',
      GameStatus.terminado,
      genres: ['Indie', 'Plataformas'],
      day: 1,
    ),
    world('Ori', GameStatus.terminado, genres: ['metroidvania'], day: 2),
    world(
      'Blasphemous',
      GameStatus.terminado,
      genres: ['Metroidvania'],
      day: 3,
    ),
    world(
      'Death Stranding',
      GameStatus.abandonado,
      genres: ['Aventura'],
      day: 4,
    ),
    world('Hades', GameStatus.jugando, genres: ['Roguelike'], day: 5),
    world('Outer Wilds', GameStatus.pendiente, genres: ['Aventura'], day: 6),
    world('Tetris', GameStatus.terminado, day: 7),
  ];

  test('finished worlds are stars and abandoned ones dark worlds; the rest are not in the sky yet', () {
    final sky = SkyMap.of(library);
    expect(sky.stars.map((s) => s.game.title).toSet(), {
      'Hollow Knight',
      'Celeste',
      'Ori',
      'Blasphemous',
      'Death Stranding',
      'Tetris',
    });
    expect(sky.lit, 5);
    expect(
      sky.stars.firstWhere((s) => s.game.title == 'Death Stranding').isLit,
      isFalse,
    );
  });

  test('a world joins its first real genre, in the catalog\'s spelling', () {
    final sky = SkyMap.of(library);
    String home(String title) =>
        sky.stars.firstWhere((s) => s.game.title == title).constellation;
    expect(
      home('Celeste'),
      'Plataformas',
      reason: 'Indie only if there is nothing else',
    );
    expect(home('Ori'), 'Metroidvania');
    expect(home('Tetris'), SkyMap.errantes);
    expect(
      SkyMap.primaryGenre(world('x', GameStatus.terminado, genres: ['Indie'])),
      'Indie',
    );
  });

  test('lines join every lit star of a constellation, and only those', () {
    final metroid = SkyMap.of(library).constellations
        .firstWhere((c) => c.genre == 'Metroidvania');
    expect(metroid.stars, hasLength(3));
    expect(metroid.lines, hasLength(2));
    final aventura = SkyMap.of(library).constellations
        .firstWhere((c) => c.genre == 'Aventura');
    expect(aventura.lines, isEmpty, reason: 'a dark world has no lines');
  });

  test('the lines are the shortest that join them, first joined first', () {
    // Every pair asked again for each line: slow, and plain to read.
    List<(int, int)> slowly(List<SkyStar> stars) {
      final lit = [
        for (final (i, s) in stars.indexed)
          if (s.isLit) i,
      ];
      final joined = [if (lit.isNotEmpty) lit.first];
      final lines = <(int, int)>[];
      while (joined.length < lit.length) {
        (int, int)? best;
        var gap = double.infinity;
        for (final a in joined) {
          for (final b in lit) {
            if (joined.contains(b)) continue;
            final d = (stars[a].position - stars[b].position).distanceSquared;
            if (d < gap) {
              gap = d;
              best = (a, b);
            }
          }
        }
        lines.add(best!);
        joined.add(best.$2);
      }
      return lines;
    }

    final rnd = math.Random(7);
    for (var round = 0; round < 40; round++) {
      final sky = SkyMap.of([
        for (var i = 0; i < 1 + rnd.nextInt(90); i++)
          world(
            'w$i',
            rnd.nextInt(3) == 0 ? GameStatus.abandonado : GameStatus.terminado,
            genres: [rnd.nextBool() ? 'RPG' : 'Puzzle'],
            day: rnd.nextInt(60),
          ),
      ]);
      for (final c in sky.constellations) {
        expect(c.lines, slowly(c.stars), reason: 'round $round, ${c.genre}');
      }
    }
  });

  test('a library of thousands is laid out at once', () {
    final watch = Stopwatch()..start();
    final sky = SkyMap.of([
      for (var i = 0; i < 1500; i++)
        world('w$i', GameStatus.terminado, genres: ['RPG'], day: i),
    ]);
    // Seconds upon seconds asking every pair again for each line; a few
    // hundredths now. Wide, so a busy machine doesn't fail it.
    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
    expect(sky.constellations.single.lines, hasLength(1499));
  });

  test('a new star never moves the old ones', () {
    final before = SkyMap.of(library);
    final after = SkyMap.of([
      ...library,
      world('Silksong', GameStatus.terminado, genres: ['Metroidvania'], day: 9),
    ]);
    for (final s in before.stars) {
      expect(
        after.stars.firstWhere((x) => x.game.id == s.game.id).position,
        s.position,
        reason: s.game.title,
      );
    }
  });

  test('constellations keep apart and inside the sky', () {
    final anchors = [for (var i = 0; i <= 24; i++) SkyMap.anchorOf(i)];
    for (var i = 0; i < anchors.length; i++) {
      for (var j = i + 1; j < anchors.length; j++) {
        expect(
          (anchors[i] - anchors[j]).distance,
          greaterThan(260),
          reason: 'slots $i and $j',
        );
      }
      expect(
        (anchors[i] - SkyMap.center).distance,
        lessThan(SkyMap.size / 2 - 250),
      );
      expect(
        (anchors[i] - SkyMap.center).distance,
        greaterThan(250),
        reason: 'Tsuki needs room',
      );
    }
  });

  test('a tap finds the nearest world within reach', () {
    final sky = SkyMap.of(library);
    final hk = sky.stars.firstWhere((s) => s.game.title == 'Hollow Knight');
    expect(
      sky.starAt(hk.position + const Offset(5, -5))?.game.title,
      'Hollow Knight',
    );
    expect(sky.starAt(SkyMap.center), isNull);
  });

  test('sky themes open with Seron', () {
    expect(SkyTheme.vacio.unlockedAt(0), isTrue);
    expect(SkyTheme.aurora.unlockedAt(14999), isFalse);
    expect(SkyTheme.byName('eclipse'), SkyTheme.eclipse);
    expect(SkyTheme.byName('nada'), SkyTheme.vacio);
  });
}
