import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sky/connections.dart';
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime(2026, 11, 1);

Game world(String title, List<String> genres, {GameStatus status = GameStatus.terminado, double hours = 0}) =>
    Game(id: title, title: title, status: status, genres: genres, hours: hours, addedAt: t0, updatedAt: t0);

void main() {
  final hk = world('Hollow Knight', ['Metroidvania', 'Indie', 'Soulslike']);
  final library = [
    hk,
    world('Ori', ['metroidvania', 'Plataformas']),
    world('Blasphemous', ['Metroidvania', 'Soulslike', 'Indie']),
    world('Elden Ring', ['Soulslike', 'RPG'], hours: 140),
    world('Dark Souls', ['Soulslike'], status: GameStatus.pendiente, hours: 300),
    world('Celeste', ['Plataformas']),
    world('FIFA', []),
  ];

  test('links worlds by shared genres, without case, never to itself', () {
    final titles = [for (final c in connectionsOf(hk, library)) c.game.title];
    expect(titles, isNot(contains('Hollow Knight')));
    expect(titles, isNot(contains('Celeste')));
    expect(titles, isNot(contains('FIFA')));
    expect(titles.toSet(), {'Ori', 'Blasphemous', 'Elden Ring', 'Dark Souls'});
  });

  test('closest first: more genres in common, then stars, then hours', () {
    final cs = connectionsOf(hk, library);
    expect(cs.first.game.title, 'Blasphemous');
    expect(cs.first.shared, ['Metroidvania', 'Soulslike', 'Indie']);
    expect([for (final c in cs.skip(1)) c.game.title], ['Elden Ring', 'Ori', 'Dark Souls']);
  });

  test('a world with no genres has no connections, and the list is capped', () {
    expect(connectionsOf(library.last, library), isEmpty);
    expect(connectionsOf(hk, library, max: 2), hasLength(2));
  });
}
