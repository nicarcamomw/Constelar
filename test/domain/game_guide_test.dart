import 'package:constelar/domain/entities/camino.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_guide.dart';
import 'package:constelar/domain/logic/logros.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t = DateTime(2027);
  final guide = GameGuide.of({
    'ways': [
      {
        'id': 'historia',
        'stops': ['Gas Station', 'Police Station', '', 'NEST'],
        'tr': ['Gasolinera', 'police station', '', 'NIDO'],
      },
      {
        'id': 'corto',
        'stops': ['Una'],
      },
      'x',
    ],
    'feats': [
      {'id': 'todo', 'n': 'Native', 'd': 'Consigue todos.', 't': 'p'},
      {'id': 'llega', 'n': 'Welcome', 'd': 'Llega.', 't': 'b', 's': 1, 'at': 1},
      {'id': 'sal', 'n': 'Rain', 'd': 'Sal.', 't': 'b', 's': 1, 'at': 2},
      {'id': 'fin', 'n': 'End', 'd': 'Termina.', 't': 'g', 's': 1},
      {'id': 'libre', 'n': 'Hats Off', 'd': 'Dispara.', 't': 'b'},
      {'id': 'una', 'n': 'Once', 'd': 'Solo ahí.', 't': 's', 'm': 1},
      {'id': 'una', 'n': 'Twice', 'd': 'Repetido.'},
      {'id': 'dlc', 'n': 'Extra', 'd': 'Más.', 'x': 'Los fantasmas'},
      {'n': 'Sin nombre propio'},
    ],
    'full': {
      'hours': [30, 30],
      'runs': 4,
    },
  })!;
  Game game({GameStatus status = GameStatus.jugando, Camino? camino}) => Game(
    id: 'r',
    title: 'Resident Evil 2',
    status: status,
    addedAt: t,
    updatedAt: t,
    camino: camino,
  );
  final way = guide.way('historia')!;
  Camino at(int n) => Camino.start(
    now: t,
    hours: 1,
    at: n,
    total: way.length,
    way: way.id,
    named: way.nameOf,
  );

  test('read from the server, without what makes no sense', () {
    expect(guide.ways, hasLength(1));
    expect(guide.logros.map((l) => l.id), [
      'todo', 'llega', 'sal', 'fin', 'libre', 'una', 'dlc', //
    ]);
    expect((guide.hours, guide.runs), ((30, 30), 4));
    expect(GameGuide.of(null), isNull);
    expect(GameGuide.of(const <String, Object?>{}), isNull);
  });

  test('a stop has its official name, and the told one if it says more', () {
    expect((way.nameOf(1), way.toldOf(1)), ('Gas Station', 'Gasolinera'));
    expect(way.toldOf(2), isNull);
    expect((way.nameOf(3), way.toldOf(3)), (null, null));
    expect((way.nameOf(0), way.nameOf(5)), (null, null));
  });

  test('the way takes its names as it goes, those jumped over too', () {
    final c = at(1).arrive(now: t, hours: 3, at: 4, named: way.nameOf);
    expect(c.stops.map((s) => s.name), [
      'Gas Station', 'Police Station', null, 'NEST', //
    ]);
    expect((c.way, c.total, c.atEnd), ('historia', 4, true));
    expect(Camino.of(c.toMap()), c);
    expect(c.without(3)!.way, 'historia');
  });

  test('one written by hand goes on as the game\'s: its words stay', () {
    final mine = Camino.start(
      now: t,
      hours: 1,
      name: 'La gasolinera',
    ).arrive(now: t, hours: 2);
    final c = mine.follow(way.id, total: way.length, named: way.nameOf);
    expect(c.stops.map((s) => s.name), ['La gasolinera', 'Police Station']);
    expect((c.total, c.way, c.stops.first.hours), (4, 'historia', 1));
  });

  test('of the story, only what the way left behind is told', () {
    List<String> veiled(Game g) => [
      for (final l in guide.logros)
        if (LogrosStanding(g, guide).veiled(l)) l.id,
    ];
    expect(veiled(game()), ['llega', 'sal', 'fin']);
    expect(veiled(game(camino: at(2))), ['sal', 'fin']);
    expect(veiled(game(camino: at(3))), ['fin']);
    // Another way's numbers aren't these.
    expect(veiled(game(camino: Camino.start(now: t, hours: 1, at: 3))), [
      'llega',
      'sal',
      'fin',
    ]);
    expect(veiled(game(status: GameStatus.terminado)), isEmpty);
    expect(veiled(game().withLogro('fin', t)), ['llega', 'sal']);
  });

  test('next, what was reached, then what can be missed', () {
    List<String> next(Game g) => [
      for (final l in LogrosStanding(g, guide).next()) l.id,
    ];
    expect(next(game()), ['una', 'libre']);
    expect(next(game(camino: at(2))), ['llega', 'una']);
    expect(next(game(camino: at(2)).withLogro('llega', t)), ['una', 'libre']);
  });

  test('counted with the game\'s own, got and taken back', () {
    var g = game().withLogro('libre', t).withLogro('dlc', t);
    final s = LogrosStanding(g, guide);
    expect((s.have, s.total, s.all), (1, 6, false));
    expect(s.tiers[LogroTier.bronce], (1, 3));
    g = g.withLogro('libre', null);
    expect(g.logros.keys, ['dlc']);
    expect(g == game(), isFalse);
    expect(g.withLogro('dlc', null), game());
  });

  test('each platform has its own list', () {
    final both = GameGuide.of({
      'feats': [
        {'id': 'todo', 'n': 'Native', 'd': 'Todos.', 't': 'p'},
        {'id': 'a', 'n': 'A', 'd': 'A.', 't': 'g'},
      ],
      'steam': [
        {'id': 'a', 'n': 'A', 'd': 'A.', 'r': 3.5},
        {'id': 'b', 'n': 'B', 'd': 'B.'},
      ],
    })!;
    (String, bool, bool) on(GameGuide g, String? platform) {
      final l = LogrosList.of(g, platform);
      return (l.all.map((x) => x.id).join(' '), l.trophies, l.borrowed);
    }

    expect(on(both, 'PlayStation 4'), ('todo a', true, false));
    expect(on(both, 'Steam Deck'), ('a b', false, false));
    expect(LogrosList.of(both, 'PC').all.first.rarity, 3.5);
    // Xbox: the same ones, without metals nor the one for having them all.
    expect(on(both, 'Xbox Series X'), ('a', false, true));
    expect(LogrosList.of(both, 'Xbox Series X').all.single.tier, isNull);
    expect(on(both, 'Switch 2'), ('', false, false));
    // Not told where: all that's known.
    expect(on(both, null), ('todo a', false, false));

    final steam = GameGuide(steam: both.steam);
    expect(on(steam, 'PlayStation 5'), ('a b', false, true));
    expect(on(steam, null), ('a b', false, false));
    expect(on(GameGuide(logros: both.logros), 'PC'), ('a', false, true));
  });
}
