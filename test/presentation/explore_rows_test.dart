import 'package:constelar/presentation/state/explore_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('"Porque te gustó"', () {
    ({String name, double? rating, DateTime at}) x(
      String name,
      double? rating,
      int month,
    ) => (name: name, rating: rating, at: DateTime(2026, month));
    String? on(
      List<({String name, double? rating, DateTime at})> items,
      DateTime day,
    ) => likedOfDay(items, (x) => x.rating, (x) => x.at, day)?.name;

    test('the most liked take turns, a day each', () {
      final items = [
        x('c', 5, 3),
        x('a', 4.5, 1),
        x('b', 5, 2),
        x('good', 4, 4),
        x('unrated', null, 5),
      ];
      final days = [
        for (var d = 0; d < 6; d++) on(items, DateTime(2026, 9, 4 + d)),
      ];
      // The clocks change in Chile on September 6: still one a day.
      expect(days.toSet(), {'a', 'b', 'c'});
      expect(days.sublist(0, 3), days.sublist(3));
      for (var d = 1; d < days.length; d++) {
        expect(days[d], isNot(days[d - 1]));
      }
      // All day long, the same.
      expect(on(items, DateTime(2026, 9, 4, 23, 59)), days.first);
    });

    test('with few at the top, those of four stars too', () {
      final items = [x('a', 5, 1), x('b', 4, 2)];
      expect(
        {for (var d = 1; d < 3; d++) on(items, DateTime(2026, 5, d))},
        {'a', 'b'},
      );
    });

    test('nothing under four stars starts one', () {
      expect(on([x('a', 3.5, 1)], DateTime(2026)), isNull);
    });
  });

  group('a row goes on', () {
    Future<(List<int>, List<int>)> ask(
      Map<int, List<int>> pages, {
      Set<int> known = const {},
      int? broken,
    }) async {
      final asked = <int>[];
      final items = await exploreUntilEnough<int, int>(
        0,
        (at) async {
          asked.add(at);
          if (at == broken) throw StateError('no signal');
          return (pages[at]!, pages.containsKey(at + 1) ? at + 1 : null);
        },
        keyOf: (x) => x,
        isNew: (x) => !known.contains(x),
      );
      return (items, asked);
    }

    final pages = {
      for (var p = 0; p < 6; p++) p: [for (var i = 0; i < 10; i++) p * 10 + i],
    };

    test('to the next page only when most of it is already kept', () async {
      expect((await ask(pages)).$2, [0]);
      final (items, asked) = await ask(pages, known: {1, 2, 3, 4, 5});
      expect(asked, [0, 1]);
      expect(items, hasLength(20));
    });

    test('three pages at most, whatever is kept', () async {
      final all = {for (var i = 0; i < 100; i++) i};
      expect((await ask(pages, known: all)).$2, [0, 1, 2]);
    });

    test('a later page that fails leaves the first ones', () async {
      final (items, _) = await ask(pages, known: {1, 2, 3}, broken: 1);
      expect(items, pages[0]);
      expect(ask(pages, broken: 0), throwsStateError);
    });

    test('a title in two pages comes once', () async {
      final (items, _) = await ask({
        0: [1, 2],
        1: [2, 3],
      });
      expect(items, [1, 2, 3]);
    });
  });

  test('the genre most share, if at least three do', () {
    expect(
      topGenre([
        ['rpg', 'accion'],
        ['rpg'],
        ['accion'],
        ['rpg'],
      ], (g) => g),
      'rpg',
    );
    expect(
      topGenre([
        ['rpg'],
        ['rpg'],
      ], (g) => g),
      isNull,
    );
  });
}
