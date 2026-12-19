import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/sun_map.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t = DateTime(2026);
  Movie m(String id, MovieStatus s, List<String> genres, {int day = 0}) =>
      Movie(
        id: id,
        title: id,
        status: s,
        genres: genres,
        addedAt: t.add(Duration(days: day)),
        updatedAt: t,
      );

  test('seen titles are embers, dropped ones ash; the rest stay out', () {
    final map = SunMap.of([
      m('a', MovieStatus.vista, ['drama']),
      m('b', MovieStatus.abandonada, ['drama']),
      m('c', MovieStatus.porVer, ['drama']),
      m('d', MovieStatus.viendo, ['comedia']),
    ]);
    expect(map.embers.map((e) => e.movie.id), ['a', 'b']);
    expect(map.lit, 1);
  });

  test('the genre with most titles goes round nearest', () {
    final map = SunMap.of([
      m('a', MovieStatus.vista, ['terror']),
      m('b', MovieStatus.vista, ['comedia']),
      m('c', MovieStatus.vista, ['comedia']),
    ]);
    expect(map.orbits.map((o) => o.genre), ['comedia', 'terror']);
    expect(map.orbits.first.radius, lessThan(map.orbits.last.radius));
  });

  test('a new title on a ring never moves the ones there', () {
    final before = SunMap.of([
      m('a', MovieStatus.vista, ['drama']),
      m('b', MovieStatus.vista, ['drama'], day: 1),
    ]);
    final after = SunMap.of([
      m('a', MovieStatus.vista, ['drama']),
      m('b', MovieStatus.vista, ['drama'], day: 1),
      m('c', MovieStatus.vista, ['drama'], day: 2),
    ]);
    for (final id in ['a', 'b']) {
      Offset at(SunMap s) =>
          s.embers.firstWhere((e) => e.movie.id == id).position;
      expect(at(after), at(before));
    }
    final a = before.embers.first;
    expect(before.emberAt(a.position + const Offset(5, 5)), a);
  });
}
