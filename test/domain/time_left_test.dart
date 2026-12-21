import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/logic/library_query.dart';
import 'package:constelar/domain/logic/time_left.dart';
import 'package:flutter_test/flutter_test.dart';

Game _g(
  String id, {
  double hours = 0,
  int? igdb,
  GameStatus s = GameStatus.pendiente,
}) {
  final t = DateTime(2026, 12, 1);
  return Game(
    id: id,
    title: id,
    status: s,
    hours: hours,
    addedAt: t,
    updatedAt: t,
    igdbId: igdb,
  );
}

void main() {
  const t = TimeToBeat(main: 27, extras: 41, complete: 61, count: 9);

  test('the story still ahead, then the story with extras, then nothing', () {
    expect(timeLeft(_g('a', hours: 5), t), (hours: 22.0, extras: false));
    expect(timeLeft(_g('a', hours: 26.2), t), (hours: 1.0, extras: false));
    expect(timeLeft(_g('a', hours: 30), t), (hours: 11.0, extras: true));
    expect(timeLeft(_g('a', hours: 50), t), isNull);
    expect(timeLeft(_g('a'), null), isNull);
  });

  test('ordered by the shortest still ahead; unknown times last', () {
    final games = [
      _g('long', igdb: 1),
      _g('unknown', igdb: 2),
      _g('half', igdb: 3, hours: 20),
      _g('short', igdb: 4),
    ];
    final times = {
      1: const TimeToBeat(main: 60, count: 1),
      3: const TimeToBeat(main: 30, count: 1),
      4: const TimeToBeat(main: 12, count: 1),
    };
    final out = const LibraryQuery(sort: LibrarySort.corto)
        .apply(games, times: times);
    expect(out.map((g) => g.id), ['half', 'short', 'long', 'unknown']);
  });

  test('what the whole library still has ahead', () {
    final ahead = aheadOf(
      [
        _g('playing', hours: 7, igdb: 1, s: GameStatus.jugando),
        _g('long', igdb: 2),
        _g('short', igdb: 3),
        _g('unknown', igdb: 4),
        _g('done', hours: 30, igdb: 1, s: GameStatus.terminado),
      ],
      {1: t, 2: const TimeToBeat(main: 60), 3: const TimeToBeat(main: 6.2)},
    );
    expect(ahead.hours, 87); // 20 + 60 + 6.2, up
    expect(ahead.worlds, 3);
    expect(ahead.shortest?.id, 'short');
    expect(ahead.shortestHours, 6.5);
    expect(aheadOf(const [], const {}).worlds, 0);
  });
}
