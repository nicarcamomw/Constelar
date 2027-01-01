import 'dart:convert';

import 'package:constelar/domain/entities/camino.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/time_left.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t = DateTime(2026, 12, 27, 21);
  Game game({Camino? camino, int progress = 0, GameStatus? status}) => Game(
    id: 'r',
    title: 'Resident Evil 2',
    status: status ?? GameStatus.jugando,
    addedAt: t,
    updatedAt: t,
    progress: progress,
    camino: camino,
  );

  test('stop by stop, or further on; what was jumped has only its number', () {
    var way = Camino.start(now: t, hours: 1, name: '  La gasolinera ');
    expect((way.at, way.here.name, way.total), (1, 'La gasolinera', null));
    way = way.arrive(now: t, hours: 2);
    expect((way.at, way.here.name), (2, null));
    way = way.arrive(now: t, hours: 5, at: 5, name: 'Las alcantarillas');
    expect(way.at, 5);
    expect(way.stops[2], const Parada());
    expect(way.here.name, 'Las alcantarillas');
    // Back isn't a way on.
    expect(way.arrive(now: t, hours: 6, at: 3), way);
  });

  test('as many as there are, never fewer than those reached', () {
    final way = Camino.start(now: t, hours: 0, at: 4, total: 2);
    expect((way.at, way.total, way.atEnd), (4, 4, true));
    expect(way.arrive(now: t, hours: 1).total, 5);
    expect(way.withTotal(null).atEnd, isFalse);
    expect(way.withTotal(8).percent, 38);
    expect(way.withTotal(null).percent, isNull);
    final far = Camino.start(now: t, hours: 0, at: 9999, total: 9999);
    expect((far.at, far.total), (Camino.maxStops, Camino.maxStops));
    expect(far.arrive(now: t, hours: 1), far);
  });

  test('the time at each, and none made up', () {
    final way = Camino.start(
      now: t,
      hours: 1,
    ).arrive(now: t, hours: 3.5).arrive(now: t, hours: 4, at: 4);
    expect(way.spentAt(0, 5), 2.5);
    expect(way.spentAt(1, 5), isNull, reason: 'the next has no hours');
    expect(way.spentAt(2, 5), isNull);
    expect(way.spentAt(3, 5), 1);
    expect(way.spentAt(3, 4), isNull, reason: 'just there');
  });

  test('rewritten, taken out, and read back the same', () {
    final way = Camino.start(
      now: t,
      hours: 1,
      total: 8,
      name: 'Uno',
    ).arrive(now: t, hours: 2, name: 'Dos', note: 'Falta la llave');
    final other = way.rewrite(0, name: 'Primero', note: ' ');
    expect(other.stops.first.name, 'Primero');
    expect(other.stops.first.note, isNull);
    expect(other.stops.first.at, way.stops.first.at);
    expect(way.without(0)!.stops.single.name, 'Dos');
    expect(way.without(0)!.without(0), isNull);
    expect(Camino.of(jsonDecode(jsonEncode(way.toMap()))), way);
    for (final bad in [
      null,
      3,
      <String, Object?>{},
      {'stops': <Object?>[]},
      {
        'stops': [1, 'x'],
      },
    ]) {
      expect(Camino.of(bad), isNull);
    }
    expect(
      Camino.of({
        'stops': [
          {'name': 4, 'at': 'x', 'hours': null},
        ],
        'total': 'x',
      })!.here,
      const Parada(),
    );
  });

  test('progress follows the way, and a further one by hand stays', () {
    final way = Camino.start(now: t, hours: 1, at: 3, total: 8);
    var g = game().walked(way);
    expect(g.progress, 25);
    g = g.walked(way.arrive(now: t, hours: 2));
    expect(g.progress, 38);
    // One taken out: back with it.
    expect(g.walked(way).progress, 25);
    expect(game(progress: 60).walked(way).progress, 60);
    // Nobody knows how many: as it was.
    expect(g.walked(way.withTotal(null)).progress, 38);
    expect(g.walked(null).progress, 38);
    final done = game(status: GameStatus.terminado, progress: 90);
    expect(done.walked(way).progress, 90);
  });

  test('what is left at this pace, once there is enough to tell', () {
    Game at(int p, double h, [GameStatus s = GameStatus.jugando]) =>
        game(progress: p, status: s).copyWith(hours: h);
    expect(paceLeft(at(38, 4.8)), 8);
    expect(paceLeft(at(50, 20)), 20);
    expect(paceLeft(at(5, 4)), isNull);
    expect(paceLeft(at(50, 0)), isNull);
    expect(paceLeft(at(100, 9)), isNull);
    expect(paceLeft(at(50, 9, GameStatus.terminado)), isNull);
  });
}
