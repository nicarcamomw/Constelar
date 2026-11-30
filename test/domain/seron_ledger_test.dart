import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:constelar/l10n/l10n.dart';

final t0 = DateTime(2026, 11, 1);
final now = DateTime(2026, 11, 29);

Game world(
  String title,
  GameStatus status, {
  double hours = 0,
  int? igdbId,
  String? id,
  DateTime? finishedAt,
}) => Game(
  id: id ?? title,
  title: title,
  status: status,
  hours: hours,
  igdbId: igdbId,
  addedAt: t0,
  updatedAt: t0.add(const Duration(days: 3)),
  finishedAt:
      finishedAt ?? (status.isStar ? t0.add(const Duration(days: 2)) : null),
);

int sum(Iterable<SeronEntry> es) => es.fold(0, (s, e) => s + e.amount);

void main() {
  group('credits', () {
    test(
      'each world is owed its arrival, its hours, its star and its 100 %',
      () {
        final cs = SeronRules.creditsFor(
          world('Celeste', GameStatus.completo, hours: 12.5),
          now,
        );
        expect(
          {for (final c in cs) c.source: c.amount},
          {
            SeronSource.mundo: 20,
            SeronSource.horas: 125,
            SeronSource.estrella: 500,
            SeronSource.completo: 300,
          },
        );
      },
    );

    test('a pending world with no hours is only owed its arrival', () {
      final cs = SeronRules.creditsFor(
        world('Outer Wilds', GameStatus.pendiente),
        now,
      );
      expect(cs.map((c) => c.source), [SeronSource.mundo]);
    });

    test('they carry the library\'s dates, never later than now', () {
      final cs = SeronRules.creditsFor(
        world('Hades', GameStatus.terminado, hours: 1),
        now,
      );
      expect(cs.firstWhere((c) => c.source == SeronSource.mundo).at, t0);
      expect(
        cs.firstWhere((c) => c.source == SeronSource.estrella).at,
        t0.add(const Duration(days: 2)),
      );
      final future = SeronRules.creditsFor(
        world('Hades', GameStatus.terminado),
        DateTime(2026, 10, 1),
      );
      expect(future.every((c) => !c.at.isAfter(DateTime(2026, 10, 1))), isTrue);
    });

    test('a world is known by its IGDB id, or by its title without case or accents', () {
      expect(
        SeronRules.worldKey(world('Hades', GameStatus.jugando, igdbId: 113112)),
        'igdb:113112',
      );
      expect(
        SeronRules.worldKey(world(' Pokémon Rojo', GameStatus.jugando)),
        SeronRules.worldKey(world('pokemon rojo', GameStatus.jugando)),
      );
    });

    test('the same world twice in the library counts once, at its best', () {
      final cs = SeronRules.creditsForAll([
        world('Hades', GameStatus.jugando, hours: 30, id: 'a'),
        world('hades', GameStatus.terminado, hours: 10, id: 'b'),
      ], now);
      expect(cs.firstWhere((c) => c.source == SeronSource.horas).amount, 300);
      expect(cs.where((c) => c.source == SeronSource.mundo), hasLength(1));
      expect(cs.where((c) => c.source == SeronSource.estrella), hasLength(1));
    });
  });

  group('the ledger', () {
    late MemorySeronRepository ledger;
    setUp(() => ledger = MemorySeronRepository());
    tearDown(() => ledger.dispose());

    Future<int> total() async => sum(await ledger.watchEntries().first);
    Future<void> sync(List<Game> games) =>
        ledger.credit(SeronRules.creditsForAll(games, now));

    test('pays each credit once', () async {
      final celeste = world('Celeste', GameStatus.completo, hours: 12);
      await sync([celeste]);
      await sync([celeste]);
      expect(await total(), 20 + 120 + 800);
    });

    test('only pays the difference when hours grow', () async {
      await sync([world('Hades', GameStatus.jugando, hours: 10)]);
      final added = await ledger.credit(
        SeronRules.creditsForAll([
          world('Hades', GameStatus.jugando, hours: 12),
        ], now),
      );
      expect(added.single.source, SeronSource.horas);
      expect(added.single.amount, 20);
    });

    test('never goes down: fewer hours, leaving the sky or deleting keep the Seron', () async {
      await sync([world('Hades', GameStatus.terminado, hours: 40)]);
      final before = await total();
      await sync([world('Hades', GameStatus.abandonado, hours: 5)]);
      await sync([]);
      expect(await total(), before);
    });

    test('adding a deleted world again doesn\'t pay twice', () async {
      await sync([world('Celeste', GameStatus.completo, id: 'one')]);
      final before = await total();
      await sync([]);
      await sync([world('celeste', GameStatus.completo, id: 'two')]);
      expect(await total(), before);
    });

    test('lines come newest first and say where they came from', () async {
      await sync([world('Celeste', GameStatus.terminado)]);
      final entries = await ledger.watchEntries().first;
      expect(entries.first.source, SeronSource.estrella);
      expect(
        lookupAppLocalizations(const Locale('es')).ledgerLine(entries.first),
        'Celeste se volvió estrella',
      );
      expect(entries.last.source, SeronSource.mundo);
    });
  });
}
