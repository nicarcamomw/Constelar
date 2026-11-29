import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/activity.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:constelar/l10n/l10n.dart';

void main() {
  final now = DateTime(2026, 11, 29, 21);
  DateTime day(int d) => DateTime(2026, 11, d);
  Set<DateTime> days(Iterable<int> ds) => {for (final d in ds) day(d)};

  test('a streak lives through today, even before today counts', () {
    final s = Streak.of(days([25, 26, 27, 28]), now);
    expect(s.current, 4);
    expect(s.start, day(25));
    expect(s.activeToday, isFalse);
    final today = Streak.of(days([27, 28, 29]), now);
    expect(today.current, 3);
    expect(today.activeToday, isTrue);
  });

  test('a gap puts it out, but the best is remembered', () {
    final s = Streak.of(days([10, 11, 12, 13, 14, 20, 21, 27]), now);
    expect(s.current, 0);
    expect(s.best, 5);
    expect(Streak.of(const {}, now).current, 0);
  });

  test('runs cross month ends', () {
    final s = Streak.of({DateTime(2026, 10, 30), DateTime(2026, 10, 31), DateTime(2026, 11, 1)}, DateTime(2026, 11, 1, 9));
    expect(s.current, 3);
  });

  test('milestones pay once per streak, and a new streak pays again', () async {
    final ledger = MemorySeronRepository();
    final week = Streak.of(days([23, 24, 25, 26, 27, 28, 29]), now);
    expect(week.nextMilestone, 14);
    await ledger.credit(week.credits(now));
    await ledger.credit(week.credits(now));
    var entries = await ledger.watchEntries().first;
    expect(entries.map((e) => e.amount).toList()..sort(), [50, 150]);
    expect(lookupAppLocalizations(const Locale('es')).ledgerLine(entries.first), anyOf('Racha de 3 días', 'Racha de 7 días'));

    final later = DateTime(2026, 12, 5, 20);
    final again = Streak.of({DateTime(2026, 12, 3), DateTime(2026, 12, 4), DateTime(2026, 12, 5)}, later);
    await ledger.credit(again.credits(later));
    entries = await ledger.watchEntries().first;
    expect(entries.where((e) => e.source == SeronSource.racha), hasLength(3));
  });

  test('activity leaves out what a world brought when it was added', () {
    final added = DateTime(2026, 11, 20, 10);
    final g = Game(id: 'g', title: 'Hades', status: GameStatus.terminado, hours: 30, addedAt: added, updatedAt: added, finishedAt: added);
    SeronEntry e(String k, SeronSource s, DateTime at) => SeronEntry(key: k, source: s, amount: 10, title: 'Hades', at: at);
    final ledger = [
      e('mundo:titulo:hades', SeronSource.mundo, added),
      e('horas:titulo:hades', SeronSource.horas, added),
      e('estrella:titulo:hades', SeronSource.estrella, added),
      e('horas:titulo:hades', SeronSource.horas, DateTime(2026, 11, 22, 23)),
    ];
    expect(Activity.days(Activity.of(ledger, [g])), {day(22)});
  });
}
