import 'dart:math' as math;

import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/month_sky.dart';
import 'package:constelar/domain/logic/racha.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 13, 18);

  Game world(String id, DateTime added) => Game(
    id: id,
    title: id,
    status: GameStatus.terminado,
    hours: 10,
    addedAt: added,
    updatedAt: added,
  );

  SeronEntry star(Game g, DateTime at) => SeronEntry(
    key: 'estrella:${SeronRules.worldKey(g)}',
    source: SeronSource.estrella,
    amount: 100,
    title: g.title,
    at: at,
  );

  SeronEntry seen(String id, DateTime at) => SeronEntry(
    key: 'vista:$id',
    source: SeronSource.solenVista,
    amount: 30,
    title: id,
    at: at,
  );

  test(
    'a star for each world finished this month, at its day, from the top',
    () {
      final a = world('a', DateTime(2026, 10, 1));
      final b = world('b', DateTime(2026, 10, 1));
      final c = world('c', DateTime(2026, 10, 1));
      final old = world('old', DateTime(2026, 10, 1));
      final stars = MonthSky.of(
        [
          star(c, DateTime(2026, 12, 12, 9)),
          star(a, DateTime(2026, 12, 1)),
          star(b, DateTime(2026, 12, 3, 12)),
          star(old, DateTime(2026, 11, 30, 23)), // last month
          seen('film', DateTime(2026, 12, 2)), // Sunny's, not Tsuki's
        ],
        [a, b, c, old],
        now,
        sunny: false,
      );
      expect(stars, hasLength(3));
      // In order of the day; the 1st at the very top.
      expect(stars.first.angle, closeTo(-math.pi / 2, 1e-9));
      expect(stars[1].angle, greaterThan(stars[0].angle));
      expect(stars[2].angle, greaterThan(stars[1].angle));
      // The 1st and the 3rd are close: joined. The 12th stands apart.
      expect([for (final s in stars) s.linked], [false, true, false]);
      for (final s in stars) {
        expect(s.reach, inInclusiveRange(0, 1));
      }
    },
  );

  test('a world that came already finished brings no star', () {
    final imported = world('imported', DateTime(2026, 12, 5, 10));
    final stars = MonthSky.of(
      [star(imported, DateTime(2026, 12, 5, 10, 0, 1))],
      [imported],
      now,
      sunny: false,
    );
    expect(stars, isEmpty);
  });

  test("Sunny's stars are what was seen; nothing after now", () {
    final stars = MonthSky.of(
      [
        seen('film', DateTime(2026, 12, 2)),
        seen('series', DateTime(2026, 12, 10)),
        seen('later', DateTime(2026, 12, 20)),
      ],
      const [],
      now,
      sunny: true,
    );
    expect(stars, hasLength(2));
  });

  test('at most a star a day for the month: the latest stay', () {
    final stars = MonthSky.of(
      [
        for (var i = 0; i < 40; i++)
          seen('t$i', DateTime(2026, 12, 1).add(Duration(hours: 7 * i))),
      ],
      const [],
      now,
      sunny: true,
    );
    expect(stars, hasLength(MonthSky.most));
  });

  test('the avatar sparks once today counts, and dims on a dark night', () {
    Racha r(int length, {bool today = false}) => Racha(
      length: length,
      best: length,
      start: DateTime(2026, 12, 13 - length),
      today: today,
    );
    final evening = DateTime(2026, 12, 13, 20, 30);
    final afternoon = DateTime(2026, 12, 13, 16);
    expect(avatarMood(r(3, today: true), evening), AvatarMood.lit);
    expect(avatarMood(r(3), evening), AvatarMood.fading);
    expect(avatarMood(r(3), afternoon), AvatarMood.calm);
    expect(
      avatarMood(r(1), evening),
      AvatarMood.calm,
      reason: 'a streak of one day goes out quietly',
    );
    expect(avatarMood(Racha.none, evening), AvatarMood.calm);
  });
}
