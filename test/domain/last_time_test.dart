import 'package:constelar/domain/entities/camino.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:constelar/domain/entities/rango.dart';
import 'package:constelar/domain/logic/last_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2027, 1, 2, 9);
  DateTime day(int d, [int h = 22]) => DateTime(2026, 12, d, h);
  final game = Game(
    id: 'r',
    title: 'Resident Evil 2',
    status: GameStatus.jugando,
    addedAt: day(1),
    updatedAt: day(1),
  );
  GameEvent session(DateTime at, double hours, [String note = '']) => GameEvent(
    gameId: 'r',
    kind: GameEventKind.session,
    at: at,
    text: GameEvent.sessionText(hours, note),
  );
  LastTime? last(Game g, [List<GameEvent> events = const []]) =>
      LastTime.of(g, events, now: now);

  test('nothing lived in it tells nothing; nor what is still fresh', () {
    expect(last(game), isNull);
    expect(last(game, [session(day(31), 2)]), isNull);
    // By the calendar: three days, though not 72 hours.
    expect(last(game, [session(day(30, 23), 2)])!.days, 3);
  });

  test('all that was done that day, and its last note', () {
    final told = last(
      game.withLogro('a', day(20, 10)).withLogro('b', day(21, 23)),
      [
        session(day(21, 23), 1),
        session(day(19), 4, 'Antes'),
        session(day(21, 10), 1.5, 'Volver al herrero'),
      ],
    )!;
    expect(
      (told.days, told.hours, told.logros, told.note),
      (12, 2.5, 1, 'Volver al herrero'),
    );
  });

  test('a change of rank counts too', () {
    final told = last(
      game.copyWith(rango: Rango.start(RangoKind.rango, Marca(at: day(25)))),
    )!;
    expect(told.days, 8);
  });

  test('a stop reached counts too', () {
    final told = last(
      game.copyWith(camino: Camino.start(now: day(25), hours: 0)),
      [session(day(20), 3, 'De otro día')],
    )!;
    expect((told.days, told.hours, told.note), (8, 0, null));
  });
}
