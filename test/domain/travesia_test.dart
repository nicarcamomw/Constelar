import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/travesias/travesia.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:constelar/l10n/l10n.dart';

void main() {
  final wed = DateTime(2026, 11, 25, 21, 30); // a Wednesday

  group('periods', () {
    test('a week runs Monday to Monday, a month first to first', () {
      final w = TravesiaPeriod.week(wed);
      expect(w.start, DateTime(2026, 11, 23));
      expect(w.end, DateTime(2026, 11, 30));
      expect(w.key, 'S2026-11-23');
      expect(
        TravesiaPeriod.week(DateTime(2026, 11, 23)).key,
        'S2026-11-23',
        reason: 'Monday starts its own week',
      );
      expect(
        TravesiaPeriod.week(DateTime(2026, 11, 29, 23, 59)).key,
        'S2026-11-23',
      );
      // Chile's clocks change on Sunday 6: the week is the same all through.
      for (var d = 7; d <= 13; d++) {
        expect(TravesiaPeriod.week(DateTime(2026, 9, d)).key, 'S2026-09-07');
      }
      for (var d = 1; d <= 6; d++) {
        final w = TravesiaPeriod.week(DateTime(2026, 9, d, 23));
        expect(w.key, 'S2026-08-31');
        expect(w.start, DateTime(2026, 8, 31));
      }
      final m = TravesiaPeriod.month(DateTime(2026, 12, 31));
      expect(m.start, DateTime(2026, 12));
      expect(m.end, DateTime(2027));
      expect(m.key, 'M2026-12');
    });
  });

  group('planner', () {
    final t0 = DateTime(2026, 11, 1);
    Game world(String title, GameStatus status, List<String> genres) => Game(
      id: title,
      title: title,
      status: status,
      genres: genres,
      addedAt: t0,
      updatedAt: t0,
    );

    test('a first week: hours, days and a star', () {
      final plan = TravesiaPlanner.plan(
        TravesiaPeriod.week(wed),
        const [],
        const [],
      );
      expect(plan.map((t) => t.kind), [
        TravesiaKind.horas,
        TravesiaKind.dias,
        TravesiaKind.terminar,
      ]);
      expect(plan.map((t) => t.target), [5, 3, 1]);
      expect(plan.map((t) => t.id), [
        'S2026-11-23:0',
        'S2026-11-23:1',
        'S2026-11-23:2',
      ]);
      expect(plan.every((t) => t.reward > 0 && t.reward % 25 == 0), isTrue);
      final es = lookupAppLocalizations(const Locale('es'));
      expect(es.travesiaDescription(plan.first), 'Suma 5 horas esta semana');
      expect(
        lookupAppLocalizations(const Locale('ja'))
            .travesiaDescription(plan.first),
        '今週5時間プレイする',
      );
    });

    test('hours grow after a week kept and ease off after one missed', () {
      final last = TravesiaPlanner.plan(
        TravesiaPeriod.week(wed.subtract(const Duration(days: 7))),
        const [],
        const [],
      ).first;
      final kept = TravesiaPlanner.plan(TravesiaPeriod.week(wed), const [], [
        last.completed(wed),
      ]).first;
      expect(kept.target, 7);
      final missed = TravesiaPlanner.plan(TravesiaPeriod.week(wed), const [], [
        last,
      ]).first;
      expect(missed.target, 4);
    });

    test(
      'the month asks for a genre the Controller has waiting, or a 100 %',
      () {
        final games = [
          world('Hades', GameStatus.jugando, ['Roguelike']),
          world('Celeste', GameStatus.terminado, ['Plataformas']),
        ];
        final month = TravesiaPlanner.plan(
          TravesiaPeriod.month(wed),
          games,
          const [],
        );
        expect(month.last.kind, TravesiaKind.genero);
        expect(month.last.genre, 'Roguelike');
        expect(
          lookupAppLocalizations(const Locale('es')).travesiaTitle(month.last),
          'Cielo de Roguelike',
        );
        final none = TravesiaPlanner.plan(
          TravesiaPeriod.month(wed),
          const [],
          const [],
        );
        expect(none.last.kind, TravesiaKind.completar);
      },
    );

    test('the same period always plans the same', () {
      final games = [
        world('A', GameStatus.jugando, ['RPG']),
        world('B', GameStatus.pendiente, ['Terror']),
      ];
      final a = TravesiaPlanner.plan(
        TravesiaPeriod.month(wed),
        games,
        const [],
      );
      final b = TravesiaPlanner.plan(
        TravesiaPeriod.month(wed),
        games,
        const [],
      );
      expect(a, b);
    });
  });

  group('progress, from the ledger', () {
    final week = TravesiaPeriod.week(wed);
    final plan = TravesiaPlanner.plan(week, const [], const []);
    SeronEntry e(String key, SeronSource s, int amount, DateTime at) =>
        SeronEntry(key: key, source: s, amount: amount, title: 'x', at: at);
    final mon = DateTime(2026, 11, 23, 20);
    final ledger = [
      e('horas:titulo:hades', SeronSource.horas, 30, mon), // 3 h
      e(
        'horas:titulo:hades',
        SeronSource.horas,
        25,
        mon.add(const Duration(hours: 2)),
      ), // same day
      e('horas:titulo:celeste', SeronSource.horas, 20, wed), // 2 h, another day
      e(
        'horas:titulo:hades',
        SeronSource.horas,
        500,
        DateTime(2026, 11, 20),
      ), // last week
      e('estrella:titulo:celeste', SeronSource.estrella, 500, wed),
      e('completo:titulo:celeste', SeronSource.completo, 300, wed),
    ];

    test('hours and days count only this week', () {
      expect(
        TravesiaProgress.of(plan[0], ledger, const []),
        7,
        reason: '75 Seron of hours = 7 h',
      );
      expect(TravesiaProgress.of(plan[1], ledger, const []), 2);
      expect(TravesiaProgress.of(plan[2], ledger, const []), 1);
    });

    test('a genre star needs the world to be of that genre', () {
      final t0 = DateTime(2026, 11, 1);
      final celeste = Game(
        id: 'c',
        title: 'Celeste',
        status: GameStatus.completo,
        genres: const ['Plataformas'],
        addedAt: t0,
        updatedAt: t0,
      );
      Travesia genre(String g) => Travesia(
        id: 'g',
        span: TravesiaSpan.semana,
        kind: TravesiaKind.genero,
        target: 1,
        reward: 1,
        start: week.start,
        end: week.end,
        genre: g,
      );
      expect(TravesiaProgress.of(genre('plataformas'), ledger, [celeste]), 1);
      expect(TravesiaProgress.of(genre('Terror'), ledger, [celeste]), 0);
    });

    test('a completed Travesía pays once, by its own key', () {
      final c = plan.first.credit(wed);
      expect(c.key, 'travesia:S2026-11-23:0');
      expect(c.source, SeronSource.travesia);
      expect(
        c.title,
        plan.first.id,
        reason: 'the line keeps the id, to be told in any language',
      );
      final line = SeronEntry(
        key: c.key,
        source: c.source,
        amount: c.amount,
        title: c.title,
        at: c.at,
      );
      final es = lookupAppLocalizations(const Locale('es'));
      expect(
        es.ledgerLine(
          line,
          travesias: (id) => id == plan.first.id ? plan.first : null,
        ),
        'Travesía cumplida: La semana larga',
      );
      expect(es.ledgerLine(line), 'Travesía cumplida');
    });

    test(
      'what a world brings when added does not count, what comes after does',
      () {
        final added = DateTime(2026, 11, 24, 10);
        final elden = Game(
          id: 'e',
          title: 'Elden Ring',
          status: GameStatus.completo,
          hours: 140,
          addedAt: added,
          updatedAt: added,
          finishedAt: added,
        );
        final brought = [
          e('horas:titulo:elden ring', SeronSource.horas, 1400, added),
          e('estrella:titulo:elden ring', SeronSource.estrella, 500, added),
          e('completo:titulo:elden ring', SeronSource.completo, 300, added),
        ];
        expect(TravesiaProgress.of(plan[0], brought, [elden]), 0);
        expect(TravesiaProgress.of(plan[2], brought, [elden]), 0);
        final later = [
          ...brought,
          e('horas:titulo:elden ring', SeronSource.horas, 30, wed),
        ];
        expect(TravesiaProgress.of(plan[0], later, [elden]), 3);
      },
    );
  });
}
