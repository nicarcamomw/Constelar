import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:constelar/domain/logic/status_spans.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2026, 3, 1);
  DateTime day(int d) => t0.add(Duration(days: d));
  Game game(GameStatus s, {DateTime? updated}) => Game(
    id: 'g',
    title: 'Hades',
    status: s,
    addedAt: t0,
    updatedAt: updated ?? t0,
  );
  GameEvent added(GameStatus? s) =>
      GameEvent(gameId: 'g', kind: GameEventKind.added, at: t0, status: s);
  GameEvent to(GameStatus s, DateTime at) =>
      GameEvent(gameId: 'g', kind: GameEventKind.status, at: at, status: s);

  test('one stretch per status, the last running to now', () {
    final spans = statusSpans(game(GameStatus.terminado, updated: day(30)), [
      added(GameStatus.pendiente),
      to(GameStatus.jugando, day(10)),
      to(GameStatus.terminado, day(30)),
    ], day(40));
    expect(spans, [
      StatusSpan(status: GameStatus.pendiente, from: t0, to: day(10)),
      StatusSpan(status: GameStatus.jugando, from: day(10), to: day(30)),
      StatusSpan(
        status: GameStatus.terminado,
        from: day(30),
        to: day(40),
        current: true,
      ),
    ]);
  });

  test('a slip of the finger is no stretch; the same status twice is one', () {
    final slip = day(10).add(const Duration(seconds: 5));
    final spans = statusSpans(game(GameStatus.jugando, updated: slip), [
      added(GameStatus.pendiente),
      to(GameStatus.abandonado, day(10)),
      to(GameStatus.jugando, slip),
      to(GameStatus.jugando, day(20)),
    ], day(25));
    expect(spans.map((s) => s.status), [
      GameStatus.pendiente,
      GameStatus.jugando,
    ]);
    expect(spans.first.to, slip, reason: 'up to where the next one starts');
    expect(spans.last.current, isTrue);
  });

  test('arrived before the journal: unknown until its first change', () {
    final spans = statusSpans(game(GameStatus.jugando, updated: day(5)), [
      added(null),
      to(GameStatus.jugando, day(5)),
    ], day(8));
    expect(spans.map((s) => s.status), [null, GameStatus.jugando]);

    final never = statusSpans(game(GameStatus.pendiente), const [], day(8));
    expect(never, [
      StatusSpan(
        status: GameStatus.pendiente,
        from: t0,
        to: day(8),
        current: true,
      ),
    ]);
  });

  test('what the library says now ends it, if the journal missed it', () {
    final spans = statusSpans(game(GameStatus.completo, updated: day(12)), [
      added(GameStatus.jugando),
    ], day(15));
    expect(spans.last.status, GameStatus.completo);
    expect(spans.last.from, day(12));
    expect(spans.first.to, day(12));
  });
}
