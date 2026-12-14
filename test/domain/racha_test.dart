import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/racha.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:flutter_test/flutter_test.dart';

final _added = DateTime(2026, 11, 1, 9);
final _game = Game(
  id: 'h',
  title: 'Hades',
  status: GameStatus.jugando,
  addedAt: _added,
  updatedAt: _added,
);

SeronEntry hours(DateTime at, {SeronSource source = SeronSource.horas}) =>
    SeronEntry(
      key: '${source.name}:titulo:hades',
      source: source,
      amount: 10,
      title: 'Hades',
      at: at,
    );

void main() {
  test('days in a row up to today, best streak and its first day', () {
    final ledger = [
      hours(DateTime(2026, 11, 10, 20)),
      hours(DateTime(2026, 11, 11, 21)),
      // a gap on the 12th
      hours(DateTime(2026, 11, 13, 8)),
      hours(DateTime(2026, 11, 14, 22)),
      hours(DateTime(2026, 11, 14, 23)), // same day twice counts once
      hours(DateTime(2026, 11, 15, 10), source: SeronSource.estrella),
    ];
    final r = Racha.of(ledger, [_game], DateTime(2026, 11, 15, 12));
    expect(r.length, 3);
    expect(r.today, isTrue);
    expect(r.start, DateTime(2026, 11, 13));
    expect(r.best, 3);
    // The week, today first: 15, 14, 13 lit; 12 dark; 11, 10 lit.
    expect(
      [for (var i = 0; i < 6; i++) r.activeAgo(i)],
      [true, true, true, false, true, true],
    );
    expect(r.lastMilestone, 3);
    expect(r.nextMilestone, 7);
    expect(r.toNext, 0);
  });

  test('a streak survives until midnight, then breaks', () {
    final ledger = [
      hours(DateTime(2026, 11, 13, 8)),
      hours(DateTime(2026, 11, 14, 8)),
    ];
    final yesterdayCounts = Racha.of(ledger, [
      _game,
    ], DateTime(2026, 11, 15, 23));
    expect(yesterdayCounts.length, 2);
    expect(yesterdayCounts.today, isFalse);
    final broken = Racha.of(ledger, [_game], DateTime(2026, 11, 16, 1));
    expect(broken.length, 0);
    expect(broken.best, 2);
  });

  test('what a world brings on arrival is not progress', () {
    final ledger = [hours(_added)]; // the hours it already had when added
    expect(Racha.of(ledger, [_game], DateTime(2026, 11, 1, 12)).length, 0);
  });

  test('Travesía payments and new worlds do not keep a streak alive', () {
    final ledger = [
      SeronEntry(
        key: 'travesia:x',
        source: SeronSource.travesia,
        amount: 100,
        title: 't',
        at: DateTime(2026, 11, 14),
      ),
      SeronEntry(
        key: 'mundo:titulo:otro',
        source: SeronSource.mundo,
        amount: 20,
        title: 'o',
        at: DateTime(2026, 11, 15),
      ),
    ];
    expect(Racha.of(ledger, [_game], DateTime(2026, 11, 15)).length, 0);
  });

  test('milestones pay once per streak, keyed by its first day', () {
    final ledger = [
      for (var d = 1; d <= 7; d++) hours(DateTime(2026, 11, 8 + d, 20)),
    ];
    final r = Racha.of(ledger, [_game], DateTime(2026, 11, 15, 21));
    expect(r.length, 7);
    expect(r.nextMilestone, 14);
    final credits = r.credits(DateTime(2026, 11, 15, 21));
    // Each world gets its light: Seron for Tsuki, Solen for Sunny.
    expect(
      [for (final c in credits) c.key],
      [
        'racha:2026-11-9:3',
        'solenRacha:2026-11-9:3',
        'racha:2026-11-9:7',
        'solenRacha:2026-11-9:7',
      ],
    );
    expect(
      [
        for (final c in credits)
          if (c.source == SeronSource.racha) c.amount,
      ],
      [50, 150],
    );
    expect(
      [
        for (final c in credits)
          if (c.source == SeronSource.solenRacha) c.amount,
      ],
      [50, 150],
    );
    expect(
      credits.every((c) => !c.source.isSolen || c.key.startsWith('solen')),
      isTrue,
    );
    // Already paid: the ledger adds nothing the second time.
    final paid = {for (final c in credits) c.key: c.amount};
    expect(SeronRules.topUp(credits, paid), isEmpty);
  });

  test('no activity, no streak', () {
    expect(
      Racha.of(const [], [_game], DateTime(2026, 11, 15)),
      same(Racha.none),
    );
    expect(Racha.none.credits(DateTime(2026)), isEmpty);
  });

  test('Tsuki and Sunny keep the same flame: a movie or an episode counts', () {
    SeronEntry solen(DateTime at, SeronSource source) => SeronEntry(
      key: '${source.name}:tmdb:129',
      source: source,
      amount: 100,
      title: 'Chihiro',
      at: at,
    );
    final ledger = [
      hours(DateTime(2026, 11, 13, 20)),
      solen(DateTime(2026, 11, 14, 21), SeronSource.solenVista),
      solen(DateTime(2026, 11, 15, 9), SeronSource.solenEpisodios),
      // Adding a movie to see later is not progress.
      solen(DateTime(2026, 11, 16, 9), SeronSource.solenObra),
    ];
    final r = Racha.of(ledger, [_game], DateTime(2026, 11, 16, 12));
    expect(r.length, 3);
    expect(r.today, isFalse);
    expect(r.start, DateTime(2026, 11, 13));
  });

  test('every day of the year follows the one before, whatever the clocks do '
      '(in Chile two days a year last 23 and 25 hours)', () {
    final ledger = [
      for (var d = 0; d < 400; d++) hours(DateTime(2026, 1, 1 + d, 21)),
    ];
    for (var d = 5; d < 400; d++) {
      // In the morning, with nothing yet today.
      final r = Racha.of(ledger.take(d), const [], DateTime(2026, 1, 1 + d, 9));
      expect((r.length, r.best, r.today), (d, d, false), reason: 'day $d');
      expect(r.start, DateTime(2026, 1, 1));
    }
  });

  test('a day that arrives later and moves the first one pays nothing '
      'twice', () {
    final now = DateTime(2026, 11, 15, 21);
    final three = [
      for (var d = 13; d <= 15; d++) hours(DateTime(2026, 11, d, 20)),
    ];
    final paidLines = [
      for (final c in Racha.of(three, const [], now).credits(now))
        SeronEntry(
          key: c.key,
          source: c.source,
          amount: c.amount,
          title: c.title,
          at: c.at,
        ),
    ];
    expect(paidLines, hasLength(2));
    final longer = Racha.of(
      [hours(DateTime(2026, 11, 12, 20)), ...three, ...paidLines],
      const [],
      now,
    );
    expect(longer.length, 4);
    expect(longer.credits(now), isEmpty);
    // Another streak, later on, is paid its own.
    final again = DateTime(2026, 11, 22, 21);
    final next = Racha.of(
      [
        ...three,
        ...paidLines,
        for (var d = 20; d <= 22; d++) hours(DateTime(2026, 11, d, 20)),
      ],
      const [],
      again,
    );
    expect([for (final c in next.credits(again)) c.amount], [50, 50]);
  });

  test('deleting a world does not turn what it brought into progress', () {
    final ledger = [
      SeronEntry(
        key: 'mundo:titulo:hades',
        source: SeronSource.mundo,
        amount: 20,
        title: 'Hades',
        at: _added,
      ),
      hours(_added),
    ];
    expect(Racha.of(ledger, const [], _added), same(Racha.none));
  });

  test('what lit today: one spark per work, latest first', () {
    final today = DateTime(2026, 11, 15, 12);
    SeronEntry line(
      String title,
      SeronSource source,
      int amount,
      DateTime at,
    ) => SeronEntry(
      key: '${source.name}:titulo:${title.toLowerCase()}',
      source: source,
      amount: amount,
      title: title,
      at: at,
    );
    final ledger = [
      // Yesterday's doesn't count today.
      line('Hades', SeronSource.horas, 10, DateTime(2026, 11, 14, 22)),
      line('Hades', SeronSource.horas, 20, DateTime(2026, 11, 15, 9)),
      line('Hades', SeronSource.horas, 5, DateTime(2026, 11, 15, 10)),
      line('Hades', SeronSource.estrella, 500, DateTime(2026, 11, 15, 10)),
      line('Dune', SeronSource.solenVista, 255, DateTime(2026, 11, 15, 11)),
      // Entering the library isn't progress.
      line('Alien', SeronSource.solenObra, 10, DateTime(2026, 11, 15, 11)),
      // What a world brought on arrival isn't either.
      line('Celeste', SeronSource.horas, 90, DateTime(2026, 11, 15, 8)),
    ];
    final celeste = Game(
      id: 'c',
      title: 'Celeste',
      status: GameStatus.terminado,
      addedAt: DateTime(2026, 11, 15, 8),
      updatedAt: DateTime(2026, 11, 15, 8),
    );
    final sparks = Racha.sparksOf(ledger, [_game, celeste], today);
    expect([for (final s in sparks) s.title], ['Dune', 'Hades']);
    expect(sparks.first.sunny, isTrue);
    expect(sparks.first.what, {SeronSource.solenVista});
    expect(sparks.last.sunny, isFalse);
    expect(sparks.last.hours, 2.5);
    expect(sparks.last.what, {SeronSource.estrella, SeronSource.horas});
  });

  test('a streak paid in Seron before Solen existed still gets its Solen', () {
    final now = DateTime(2026, 11, 15, 21);
    final ledger = [
      for (var d = 13; d <= 15; d++) hours(DateTime(2026, 11, d, 20)),
      SeronEntry(
        key: 'racha:2026-11-13:3',
        source: SeronSource.racha,
        amount: 50,
        title: '3',
        at: DateTime(2026, 11, 15, 20),
      ),
    ];
    final due = Racha.of(ledger, const [], now).credits(now);
    expect(due.single.source, SeronSource.solenRacha);
    expect(due.single.amount, 50);
  });

  test('the hour the day usually lights: the middle of each day\'s first', () {
    final now = DateTime(2026, 11, 20, 12);
    final ledger = [
      for (final (day, hour, minute) in [
        (13, 21, 0),
        (14, 19, 30),
        (14, 23, 0), // not the day's first
        (15, 20, 15),
        (16, 22, 0),
        (17, 20, 45),
      ])
        hours(DateTime(2026, 11, day, hour, minute)),
      // Today's doesn't count yet: the habit is of the days gone.
      hours(DateTime(2026, 11, 20, 8)),
    ];
    expect(Racha.usualMinute(ledger, [_game], now), 20 * 60 + 45);
    // Too few days to know a habit by.
    expect(Racha.usualMinute(ledger.take(3), [_game], now), isNull);
    // What a world brought when it arrived is no habit.
    final arrival = [
      for (var d = 1; d <= 6; d++)
        SeronEntry(
          key: 'mundo:titulo:w$d',
          source: SeronSource.mundo,
          amount: 0,
          title: 'w$d',
          at: DateTime(2026, 11, 10 + d, 3),
        ),
      for (var d = 1; d <= 6; d++)
        SeronEntry(
          key: 'horas:titulo:w$d',
          source: SeronSource.horas,
          amount: 50,
          title: 'w$d',
          at: DateTime(2026, 11, 10 + d, 3),
        ),
    ];
    expect(Racha.usualMinute(arrival, [_game], now), isNull);
  });
}
