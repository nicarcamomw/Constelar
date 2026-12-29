import 'dart:math' as math;

import 'package:constelar/domain/logic/once_each.dart';
import 'package:constelar/domain/logic/surprise.dart';
import 'package:constelar/presentation/state/explore_providers.dart'
    show exploreInRound, ownFamilies;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('each title in one row', () {
    List<int> share(
      OnceEach o,
      String row,
      List<int> came, {
      int? most,
      bool whole = false,
    }) => o.share(row, came, (x) => x, most: most, whole: whole);

    test('who asks first has it, and keeps it', () {
      final o = OnceEach();
      expect(share(o, 'b', [1, 2, 3, 4]), [1, 2, 3, 4]);
      // Above it, but later: what's on the screen stays where it is.
      expect(share(o, 'a', [3, 4, 5, 6, 7]), [5, 6, 7]);
      expect(share(o, 'b', [1, 2, 3, 4]), [1, 2, 3, 4]);
      // Another round of b: what it leaves, a takes on its own next one.
      expect(share(o, 'b', [8, 9, 10]), [8, 9, 10]);
      expect(share(o, 'a', [3, 5, 6, 7, 8]), [3, 5, 6, 7]);
    });

    test('a ranking is whole: the others give it up', () {
      final o = OnceEach();
      share(o, 'a', [1, 2, 3, 4, 5]);
      expect(share(o, 'top', [2, 3], whole: true), [2, 3]);
      expect(share(o, 'a', [1, 2, 3, 4, 5]), [1, 4, 5]);
    });

    test('a row left with next to nothing gives nothing, and takes nothing; '
        'one that is short on its own stays', () {
      final o = OnceEach();
      share(o, 'a', [1, 2, 3, 4]);
      expect(share(o, 'b', [1, 2, 3, 5, 6]), isEmpty);
      expect(share(o, 'c', [5, 6]), [5, 6]);
    });

    test('some of it only, a title twice only once, and rows that go leave '
        'theirs', () {
      final o = OnceEach();
      expect(share(o, 'a', [1, 1, 2, 3, 4], most: 3), [1, 2, 3]);
      o.only({'b'});
      expect(share(o, 'b', [1, 2, 3]), [1, 2, 3]);
      o.clear();
      expect(share(o, 'c', [1, 2, 3]), [1, 2, 3]);
    });
  });

  group('a taste', () {
    Map<String, int> taste(List<(List<String>, double?, bool, bool)> all) =>
        tasteOf(
          all,
          genres: (x) => x.$1,
          rating: (x) => x.$2,
          finished: (x) => x.$3,
          dropped: (x) => x.$4,
        );

    test('what was loved counts most; what was left, against', () {
      final t = taste([
        (['drama', 'terror', 'crimen'], 5, true, false),
        (['terror'], null, false, true),
        (['comedia'], null, true, false),
        (['accion'], 1, true, false),
        (['guerra'], null, false, false),
      ]);
      expect(t, {'drama': 4, 'terror': 2, 'comedia': 1, 'accion': -2});
    });

    test('luck leans to what is liked, never to what is not', () {
      final luck = math.Random(1), times = <String, int>{};
      for (var i = 0; i < 400; i++) {
        final g = genreByLuck({'a': 9, 'b': 1, 'no': -3}, luck)!;
        times[g] = (times[g] ?? 0) + 1;
      }
      expect(times.keys.toSet(), {'a', 'b'});
      expect(times['a']!, greaterThan(times['b']! * 4));
      expect(genreByLuck({'no': -1}, luck), isNull);
    });
  });

  group('a surprise', () {
    Surprises<int> of(
      Future<List<int>> Function(String? genre, int page) ask, {
      Set<int> had = const {},
      Map<String, int> taste = const {'drama': 1},
    }) => Surprises(
      taste: () => taste,
      ask: ask,
      keyOf: (x) => x,
      isNew: (x) => !had.contains(x),
      luck: math.Random(3),
    );

    test(
      'never one that is had, nor the same twice while there are others',
      () async {
        final s = of((g, p) async => g == null ? [] : [1, 2, 3, 4], had: {2});
        final came = [for (var i = 0; i < 3; i++) (await s.next())!];
        expect({for (final x in came) x.title}, {1, 3, 4});
        expect({for (final x in came) x.genre}, {'drama'});
        // All of them offered: from the start.
        expect((await s.next())!.title, isNot(2));
      },
    );

    test(
      'the genre has nothing left: the best of all, and it says so',
      () async {
        final s = of((g, p) async => g == null ? [7] : [2], had: {2});
        expect(await s.next(), (title: 7, genre: null));
      },
    );

    test('nothing new anywhere: nothing; no signal: said', () async {
      expect(await of((g, p) async => [1], had: {1}).next(), isNull);
      expect(
        of((g, p) async => throw StateError('x')).next(),
        throwsStateError,
      );
    });
  });

  test(
    'pulled down, a row starts further in; past the end, from the first',
    () async {
      Future<List<int>> on(int round) => exploreInRound<int, int>(
        round,
        const [1, 2, 3],
        (at) async => (
          at == 3 ? <int>[] : [for (var i = 0; i < 20; i++) at * 100 + i],
          null,
        ),
        keyOf: (x) => x,
        isNew: (_) => true,
      );
      expect((await on(0)).first, 100);
      expect((await on(1)).first, 200);
      expect((await on(2)).first, 100);
      expect((await on(3)).first, 100);
    },
  );

  test('the consoles are the Controller\'s own, the most used first', () {
    expect(
      ownFamilies([
        'Switch',
        'PC',
        'Steam Deck',
        'PlayStation 5',
        'PC',
        'PlayStation 4',
        'Super Nintendo',
        'La consola de mi primo',
      ]).map((f) => f.name),
      ['pc', 'playstation', 'nintendo'],
    );
    expect(ownFamilies(const []), isEmpty);
  });
}
