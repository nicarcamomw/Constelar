import 'dart:convert';

import 'package:constelar/domain/entities/rango.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DateTime day(int d) => DateTime(2026, 12, d);
  final fighter = Escala.known[191692]!;
  Marca rank(int tier, int? level, int d, {int season = 1, String? note}) =>
      Marca(at: day(d), tier: tier, level: level, season: season, note: note);

  test('the higher the level the higher, or the lower where 1 is the top', () {
    expect(fighter.height(6, 2), greaterThan(fighter.height(6, 1)));
    expect(fighter.height(7, null), greaterThan(fighter.height(6, 5)));
    final league = Escala.known[115]!;
    expect(league.height(3, 1), greaterThan(league.height(3, 4)));
    expect(league.height(4, 4), greaterThan(league.height(3, 1)));
    // The highest ones have no levels.
    expect((league.levelsOf(6), league.levelsOf(7)), (4, 0));
  });

  test('each change is one more, and the best is the first time', () {
    var r = Rango.start(RangoKind.rango, rank(5, 5, 1), scale: fighter);
    r = r.told(rank(6, 2, 2)).told(rank(6, 1, 3)).told(rank(6, 2, 4));
    expect((r.marks.length, r.best), (4, 1));
    // The same rank again: only its note, and the day it was reached stays.
    r = r.told(rank(6, 2, 9, note: ' Antiaéreos '));
    expect((r.marks.length, r.here.note, r.here.at), (4, 'Antiaéreos', day(4)));
    // In another season it's another.
    r = r.told(rank(6, 2, 10, season: 2));
    expect((r.marks.length, r.seasons), (5, 2));
  });

  test('a season is one star, told again until another starts', () {
    Marca at(int place, int season, int d, [int? won]) =>
        Marca(at: day(d), place: place, season: season, won: won);
    var r = Rango.start(RangoKind.temporada, at(8, 1, 1));
    r = r.told(at(4, 1, 2, 9));
    expect((r.marks.length, r.here.place, r.here.won), (1, 4, 9));
    r = r.told(at(1, 2, 3));
    expect((r.marks.length, r.best, r.height(r.here)), (2, 1, 1));
    // Further down than the table had.
    r = r.told(at(24, 3, 4));
    expect((r.teams, r.height(r.here)), (24, 0));
  });

  test('other ranks: each goes to its own name, or to its place', () {
    final r = Rango.start(
      RangoKind.rango,
      rank(2, 2, 1),
      scale: const Escala(['a', 'b', 'c'], levels: 3),
    ).told(rank(1, 1, 2));
    final now = r.withScale(const Escala(['b', 'z'], levels: 1));
    expect([for (final m in now.marks) (m.tier, m.level)], [(1, 1), (0, 1)]);
  });

  test('taken out, and none left', () {
    final r = Rango.start(RangoKind.rango, rank(1, 1, 1)).told(rank(2, 1, 2));
    expect(r.without(0)!.marks.single.tier, 2);
    expect(r.without(0)!.without(0), isNull);
    expect(r.without(7), r);
  });

  test('written down and read back the same; anything else, nothing', () {
    var r = Rango.start(RangoKind.rango, rank(1, 2, 1), scale: fighter);
    r = r.told(rank(7, null, 2, season: 3, note: 'x'));
    final s = Rango.start(
      RangoKind.temporada,
      Marca(at: day(1), place: 2, won: 18, drawn: 6, lost: 0, season: 3),
      teams: 18,
    );
    for (final x in [r, s]) {
      expect(Rango.of(jsonDecode(jsonEncode(x.toMap()))), x);
    }
    for (final junk in [
      null,
      7,
      const {},
      const {'kind': 'rango', 'marks': <Object>[]},
      const {
        'kind': 'otro',
        'marks': [
          {'at': 1},
        ],
      },
    ]) {
      expect(Rango.of(junk), isNull);
    }
    // Out of its ranks: the nearest there is.
    final far = Rango.of(const {
      'kind': 'rango',
      'scale': {
        'names': ['a', 'b'],
        'levels': 99,
      },
      'marks': [
        {'at': 1, 'tier': 30, 'level': 9, 'season': -4},
        {'tier': 1},
      ],
    })!;
    expect(
      (far.marks.length, far.here.tier, far.here.level, far.here.season),
      (1, 1, 9, 1),
    );
  });

  test('never more than it holds: the oldest go', () {
    var r = Rango.start(RangoKind.rango, rank(0, 1, 1));
    for (var i = 1; i < Rango.maxMarks + 5; i++) {
      r = r.told(rank(i.isEven ? 0 : 1, 1, 2));
    }
    expect(r.marks.length, Rango.maxMarks);
  });

  test('the ranks as they are written', () {
    expect(Escala.read(' Kyu, Dan ,,dan\nRey、#神 '), ['Kyu', 'Dan', 'Rey', '神']);
    expect(Escala.read(' , '), isEmpty);
  });

  test('which worlds have no end', () {
    RangoKind? of(
      List<String> genres, {
      int? id,
      List<String> modes = const [],
    }) => rangoKindOf(igdbId: id, genres: genres, modes: modes);
    expect(of(['Acción', 'Lucha']), RangoKind.rango);
    expect(of(['Simulación', 'Deportes']), RangoKind.temporada);
    expect(of(['Carreras', 'Mundo abierto']), RangoKind.temporada);
    expect(of(['Lucha', 'Aventura']), RangoKind.rango);
    expect(of(['Lucha', 'Aventura', 'RPG']), isNull);
    expect(of(['Aventura', 'Carreras']), isNull);
    // World of Warcraft, and Counter-Strike 2.
    expect(of(['RPG'], modes: ['multi', 'mmo']), isNull);
    expect(
      of(['Shooter'], id: 242408, modes: ['single', 'multi']),
      RangoKind.rango,
    );
    expect(of(['Shooter']), isNull);
    expect(of(['Shooter'], modes: ['multi']), RangoKind.rango);
    expect(of(['Shooter'], modes: ['single', 'multi']), isNull);
    expect(of(['Aventura'], modes: ['coop']), isNull);
    expect(of(['Carreras', 'Deportes'], id: 11198), RangoKind.rango);
    expect(of(['Estrategia'], id: 120176), RangoKind.rango);
    expect(of(['Estrategia'], id: 1279), RangoKind.rango);
  });
}
