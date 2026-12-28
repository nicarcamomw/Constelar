import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/travesias/travesia.dart';
import 'package:constelar/presentation/state/home_widget_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/state/travesia_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

void main() {
  // The week of Monday 7 December 2026: its last night is Sunday 13's.
  final week = TravesiaPeriod.week(DateTime(2026, 12, 9));
  final sunday = DateTime(2026, 12, 13, 23, 40);

  /// An hour asked for that week, crossed on Sunday night from the home
  /// screen, and Constelar opened at [now].
  Future<Travesia> openedAt(DateTime now) async {
    final before = DateTime(2026, 11, 20);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'h',
          title: 'Hades',
          status: GameStatus.jugando,
          addedAt: before,
          updatedAt: before,
          hours: 3,
        ),
      ]),
    );
    final asked = Travesia(
      id: '${week.key}:0',
      span: week.span,
      kind: TravesiaKind.horas,
      target: 1,
      reward: 100,
      start: week.start,
      end: week.end,
    );
    await store.travesias.addAll([asked]);
    final c = ProviderContainer(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    c
      ..listen(progressKeeperProvider, (_, _) {})
      ..listen(travesiaKeeperProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await HomeWidget.applySteps(c, [
      {'kind': 'hour', 'id': 'h', 'at': sunday.millisecondsSinceEpoch},
    ]);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return (await store.travesias.watchAll().first).firstWhere(
      (t) => t.id == asked.id,
    );
  }

  test(
    'crossed on its last night and known the next day, it is paid',
    () async {
      expect((await openedAt(DateTime(2026, 12, 14, 9))).isDone, isTrue);
    },
  );

  test('one long gone stays as it was', () async {
    expect((await openedAt(DateTime(2026, 12, 20, 9))).isDone, isFalse);
  });
}
