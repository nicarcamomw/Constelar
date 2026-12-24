import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/library_query.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime(2026, 11, 1);

Game game(
  String title,
  GameStatus status, {
  double hours = 0,
  double? rating,
  List<String> genres = const [],
  String? platform,
  int day = 0,
}) => Game(
  id: title,
  title: title,
  status: status,
  hours: hours,
  rating: rating,
  genres: genres,
  platform: platform,
  addedAt: t0,
  updatedAt: t0.add(Duration(days: day)),
);

void main() {
  group('owned', () {
    test('"Comprados" keeps only what you have, on top of the status', () {
      final games = [
        game('Hades', GameStatus.jugando).copyWith(owned: true),
        game('Celeste', GameStatus.pendiente).copyWith(owned: true),
        game('Tunic', GameStatus.pendiente),
      ];
      const owned = LibraryQuery(ownedOnly: true);
      expect(owned.apply(games).map((g) => g.title), ['Hades', 'Celeste']);
      expect(
        owned
            .copyWith(status: GameStatus.pendiente)
            .apply(games)
            .map((g) => g.title),
        ['Celeste'],
      );
      expect(LibraryStats.of(games).owned, 2);
    });

    test('owned counts for equality, and copyWith keeps it', () {
      final g = game('Hades', GameStatus.jugando).copyWith(owned: true);
      expect(g == game('Hades', GameStatus.jugando), isFalse);
      expect(g.copyWith(hours: 3).owned, isTrue);
    });
  });

  group('Game.withStatus', () {
    test('becoming a star stamps finishedAt once, leaving clears it', () {
      final g = game('Celeste', GameStatus.jugando);
      final finished = g.withStatus(
        GameStatus.terminado,
        DateTime(2026, 11, 5),
      );
      expect(finished.finishedAt, DateTime(2026, 11, 5));
      final full = finished.withStatus(
        GameStatus.completo,
        DateTime(2026, 11, 9),
      );
      expect(
        full.finishedAt,
        DateTime(2026, 11, 5),
        reason: 'already a star: keeps the first date',
      );
      expect(full.progress, 100);
      expect(
        full
            .withStatus(GameStatus.abandonado, DateTime(2026, 11, 10))
            .finishedAt,
        isNull,
      );
    });

    test('out of 100 %, its full progress goes; one set by hand stays', () {
      final at = DateTime(2026, 12, 24);
      final full = game(
        'Celeste',
        GameStatus.jugando,
      ).withStatus(GameStatus.completo, at);
      expect(full.withStatus(GameStatus.jugando, at).progress, 0);
      expect(full.withStatus(GameStatus.terminado, at).progress, 0);
      expect(
        full.copyWith(progress: 80).withStatus(GameStatus.jugando, at).progress,
        80,
      );
      // Full by hand, never at 100 %: nobody asked for less.
      expect(
        game(
          'Hades',
          GameStatus.jugando,
        ).copyWith(progress: 100).withStatus(GameStatus.terminado, at).progress,
        100,
      );
    });

    test('a move taken back leaves what was done since', () {
      final at = DateTime(2026, 12, 24);
      final before = game('Celeste', GameStatus.jugando).copyWith(progress: 60);
      final moved = before.withStatus(GameStatus.completo, at);
      final back = moved
          .copyWith(hours: 9, rating: 4.5)
          .takenBack(before, moved);
      expect(back.status, GameStatus.jugando);
      expect(back.progress, 60);
      expect(back.finishedAt, isNull);
      expect(back.hours, 9);
      expect(back.rating, 4.5);
      // Moved elsewhere since: that later choice stays.
      final later = moved.withStatus(GameStatus.abandonado, at);
      expect(later.takenBack(before, moved), later);
    });

    test('same status is a no-op', () {
      final g = game('Hades', GameStatus.jugando);
      expect(
        identical(g.withStatus(GameStatus.jugando, DateTime(2027)), g),
        isTrue,
      );
    });

    test('initials', () {
      expect(game('Hollow Knight', GameStatus.jugando).initials, 'HK');
      expect(game('celeste', GameStatus.jugando).initials, 'CE');
      expect(game('  ', GameStatus.jugando).initials, '?');
      // An emoji is one character, never half of it.
      expect(game('🎮 Zone', GameStatus.jugando).initials, '🎮Z');
      expect(game('🎮🕹x', GameStatus.jugando).initials, '🎮🕹');
    });

    test('copyWith can clear nullable fields', () {
      final g = game('Hades', GameStatus.jugando, rating: 5, platform: 'PC');
      final cleared = g.copyWith(rating: null, platform: null);
      expect(cleared.rating, isNull);
      expect(cleared.platform, isNull);
      expect(
        g.copyWith(hours: 3).rating,
        5,
        reason: 'untouched fields are kept',
      );
    });
  });

  group('LibraryQuery', () {
    final games = [
      game(
        'Pokémon Rojo',
        GameStatus.terminado,
        hours: 40,
        rating: 4,
        genres: ['RPG'],
        day: 1,
      ),
      game(
        'Celeste',
        GameStatus.completo,
        hours: 12,
        rating: 5,
        genres: ['Plataformas'],
        day: 3,
      ),
      game(
        'Hades',
        GameStatus.jugando,
        hours: 48,
        genres: ['Roguelike'],
        platform: 'Switch',
        day: 2,
      ),
      game('Outer Wilds', GameStatus.pendiente, day: 0),
    ];

    List<String> titles(LibraryQuery q) => [
      for (final g in q.apply(games)) g.title,
    ];

    test('recent first by default', () {
      expect(titles(const LibraryQuery()), [
        'Celeste',
        'Hades',
        'Pokémon Rojo',
        'Outer Wilds',
      ]);
    });

    test('filters by status', () {
      expect(titles(const LibraryQuery(status: GameStatus.jugando)), ['Hades']);
    });

    test(
      'search ignores case and accents, and looks at genres and platform',
      () {
        expect(titles(const LibraryQuery(search: 'POKEMON')), ['Pokémon Rojo']);
        expect(titles(const LibraryQuery(search: 'rogue')), ['Hades']);
        expect(titles(const LibraryQuery(search: 'switch')), ['Hades']);
      },
    );

    test('sorts by hours, rating and title', () {
      expect(
        titles(const LibraryQuery(sort: LibrarySort.horas)).first,
        'Hades',
      );
      expect(titles(const LibraryQuery(sort: LibrarySort.nota)).take(2), [
        'Celeste',
        'Pokémon Rojo',
      ]);
      expect(titles(const LibraryQuery(sort: LibrarySort.titulo)), [
        'Celeste',
        'Hades',
        'Outer Wilds',
        'Pokémon Rojo',
      ]);
    });

    test('stats count stars including 100 %', () {
      final s = LibraryStats.of(games);
      expect(s.total, 4);
      expect(s.stars, 2);
      expect(s.totalHours, 100);
    });
  });

  group('Seron', () {
    test('finishing, 100 % and hours add up', () {
      expect(
        SeronRules.of([game('a', GameStatus.pendiente)]),
        SeronRules.added,
      );
      expect(
        SeronRules.of([game('b', GameStatus.terminado, hours: 10)]),
        SeronRules.added + 100 + SeronRules.finished,
      );
      expect(
        SeronRules.of([game('c', GameStatus.completo)]),
        SeronRules.added + SeronRules.completed,
      );
      expect(SeronRules.completed, 800);
    });

    test('ranks open at levels, Usurpador at the very top', () {
      expect(SeronStanding(0).rank, Rank.controlador);
      expect(SeronStanding(2399).rank, Rank.controlador);
      expect(SeronStanding(2400).rank, Rank.viajero);
      expect(SeronStanding(2400).level, 25);
      expect(SeronStanding(4918).progress, closeTo(0.5, 1e-9));
      expect(SeronStanding(4918).toNext, 2518);
      expect(SeronStanding(250713).rank, Rank.heraldo);
      expect(SeronStanding(250714).rank, Rank.usurpador);
      expect(SeronStanding(250714).toNext, isNull);
    });

    test('levels: 100 each, plus a share growing with the level', () {
      expect(SeronStanding(0).level, 1);
      expect(SeronStanding(99).level, 1);
      expect(SeronStanding(100).level, 2);
      expect(SeronStanding(199).level, 2);
      expect(SeronStanding(200).level, 3);
      expect(SeronStanding(900).level, 10);
      expect(SeronStanding.levelStart(100), 10010);
      expect(SeronStanding.levelStart(1000), 250714);
      expect(SeronStanding(250).toNextLevel, 50);
      expect(SeronStanding(250).levelProgress, closeTo(0.5, 1e-9));
      // Each level costs at least as much as the one before.
      for (var l = 2; l < SeronStanding.maxLevel; l++) {
        expect(
          SeronStanding.levelStart(l + 1) - SeronStanding.levelStart(l) >=
              SeronStanding.levelStart(l) - SeronStanding.levelStart(l - 1),
          isTrue,
          reason: 'Nv. $l',
        );
      }
      // The top holds: no level past it, the ring full.
      final top = SeronStanding(10000000);
      expect(top.level, SeronStanding.maxLevel);
      expect(top.toNextLevel, 0);
      expect(top.levelProgress, 1);
      for (
        var s = 0;
        s < SeronStanding.levelStart(SeronStanding.maxLevel);
        s += 997
      ) {
        final st = SeronStanding(s);
        expect(
          SeronStanding.levelStart(st.level) <= s &&
              s < SeronStanding.levelStart(st.level + 1),
          isTrue,
          reason: '$s',
        );
      }
    });
  });
}
