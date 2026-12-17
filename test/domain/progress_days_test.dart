import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/racha.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/stats/year_review.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final games = [
    Game(
      id: 'g1',
      title: 'Hollow Knight',
      status: GameStatus.jugando,
      addedAt: DateTime(2026, 11, 1, 9),
      updatedAt: DateTime(2026, 11, 1, 9),
    ),
  ];
  SeronEntry line(SeronSource s, DateTime at) => SeronEntry(
    key: '${s.name}:g1:$at',
    source: s,
    amount: 10,
    title: 'x',
    at: at,
  );
  final ledger = [
    // What the world brought on arrival: not a day of progress.
    line(SeronSource.mundo, DateTime(2026, 11, 1, 9)),
    line(SeronSource.horas, DateTime(2026, 11, 1, 9)),
    for (var d = 10; d <= 16; d++)
      line(SeronSource.horas, DateTime(2026, 12, d, 21, d)),
    line(SeronSource.solenEpisodios, DateTime(2026, 12, 17, 8, 30)),
    line(SeronSource.solenEpisodios, DateTime(2026, 12, 17, 23)),
  ];
  final now = DateTime(2026, 12, 17, 23, 30);

  test('the ledger read once says what each asked for itself', () {
    final days = ProgressDays.of(ledger, games);
    final once = Racha.of(ledger, games, now, days: days);
    final alone = Racha.of(ledger, games, now);
    expect(once.length, alone.length);
    expect(once.length, 8);
    expect(once.today, isTrue);
    expect(once.recent, alone.recent);
    expect(
      Racha.usualMinute(ledger, games, now, days: days),
      Racha.usualMinute(ledger, games, now),
    );
    expect(Racha.usualMinute(ledger, games, now), 21 * 60 + 13);
    expect(
      YearReview.activeDaysOf(
        year: 2026,
        games: games,
        ledger: ledger,
        days: days,
      ),
      {
        for (var d = 10; d <= 17; d++)
          DateTime.utc(2026, 12, d).difference(DateTime.utc(2026)).inDays,
      },
    );
    expect(days.inYear(2025), isEmpty);
  });

  test('only what changed is credited again', () {
    final a = ['a1', 'b1', 'c1'];
    expect(changedSince(null, a, (x) => x[0]), a);
    expect(changedSince(a, a, (x) => x[0]), isEmpty);
    expect(changedSince(a, ['a1', 'b2', 'c1', 'd1'], (x) => x[0]), [
      'b2',
      'd1',
    ]);
  });
}
