import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/logic/release_day.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:flutter_test/flutter_test.dart';

Game _game(
  String id, {
  GameStatus status = GameStatus.pendiente,
  DateTime? added,
}) => Game(
  id: id,
  title: 'Juego $id',
  status: status,
  igdbId: 100,
  addedAt: added ?? DateTime(2026, 10, 1),
  updatedAt: DateTime(2026, 10, 1),
);

Movie _series(
  String id, {
  MovieStatus status = MovieStatus.viendo,
  DateTime? added,
}) => Movie(
  id: 'tv:$id',
  tmdbId: int.parse(id),
  isSeries: true,
  title: 'Serie $id',
  status: status,
  addedAt: added ?? DateTime(2026, 10, 1),
  updatedAt: DateTime(2026, 10, 1),
);

void main() {
  final now = DateTime(2026, 12, 7, 20);

  test('an awaited game out lately, after it was added, is news', () {
    final cache = ReleaseCache(
      items: {
        'g:a': ReleaseInfo(date: DateTime(2026, 12, 5)), // out 2 days ago
        'g:b': ReleaseInfo(date: DateTime(2026, 12, 20)), // still to come
        'g:c': ReleaseInfo(date: DateTime(2026, 9, 1)), // long out
        'g:d': ReleaseInfo(date: DateTime(2026, 12, 6)), // already playing
        'g:e': ReleaseInfo(date: DateTime(2026, 12, 6)), // added after it
      },
    );
    final list = estrenos(
      games: [
        _game('a'),
        _game('b'),
        _game('c'),
        _game('d', status: GameStatus.jugando),
        _game('e', added: DateTime(2026, 12, 6, 18)),
      ],
      movies: const [],
      cache: cache,
      now: now,
    );
    expect(list.map((e) => e.id), ['a']);
    expect(list.single.kind, EstrenoKind.game);
    expect(list.single.key, 'g:a');
  });

  test('a year ending is no launch for a game of which only that year is '
      'known: it stays to come; a real day is one', () {
    final cache = ReleaseCache.parse(
      ReleaseCache(
        items: {
          'g:a': ReleaseInfo(date: DateTime(2026, 12, 31)),
          'g:b': ReleaseInfo(
            date: DateTime(2026, 12, 31),
            said: DatePrecision.day,
          ),
          'g:c': ReleaseInfo(
            date: DateTime(2026, 11, 30),
            said: DatePrecision.month,
          ),
        },
      ).encode(),
    );
    List<String> out(DateTime now) => [
      for (final e in estrenos(
        games: [_game('a'), _game('b'), _game('c')],
        movies: const [],
        cache: cache,
        now: now,
      ))
        e.id,
    ];
    expect(out(DateTime(2026, 12, 31, 12)), ['b']);
    expect(out(DateTime(2027, 1, 3)), ['b']);
    expect(cache.comingAfter(DateTime(2026, 12, 31, 12)), {'a'});
    expect(cache.comingAfter(DateTime(2026, 12, 2)), {'a', 'b', 'c'});
    expect(cache.comingAfter(DateTime(2027, 2)), isEmpty);
  });

  test('a followed series with an episode out this week is news, '
      'each episode its own', () {
    final cache = ReleaseCache(
      items: {
        'tv:1': ReleaseInfo(date: DateTime(2026, 12, 4), season: 2, episode: 3),
        'tv:2': ReleaseInfo(date: DateTime(2026, 11, 1)), // too long ago
        'tv:3': ReleaseInfo(date: DateTime(2026, 12, 6)), // not followed
        'tv:4': ReleaseInfo(date: DateTime(2026, 12, 6)), // seen whole
      },
    );
    final list = estrenos(
      games: const [],
      movies: [
        _series('1'),
        _series('2'),
        _series('3', status: MovieStatus.porVer),
        _series('4', status: MovieStatus.vista),
      ],
      cache: cache,
      now: now,
    );
    expect(list.map((e) => e.id), ['tv:4', 'tv:1']); // newest first
    final e = list.last;
    expect((e.season, e.episode), (2, 3));
    expect(e.key, 'tv:1@2026-12-04');
  });

  test('what to ask about: waiting games not long out, followed series', () {
    expect(isAwaited(_game('a'), null, now), isTrue);
    expect(
      isAwaited(_game('a'), ReleaseInfo(date: DateTime(2026, 12, 1)), now),
      isTrue,
    );
    expect(
      isAwaited(_game('a'), ReleaseInfo(date: DateTime(2026, 6, 1)), now),
      isFalse,
    );
    expect(
      isAwaited(_game('a', status: GameStatus.jugando), null, now),
      isFalse,
    );
    expect(isFollowed(_series('1')), isTrue);
    expect(isFollowed(_series('1', status: MovieStatus.abandonada)), isFalse);
  });

  test('asked again half a day later, and at once if the clock was ahead', () {
    final now = DateTime(2026, 12, 7, 20);
    bool stale(DateTime? at) => ReleaseCache(checkedAt: at).isStale(now);
    expect(stale(null), isTrue);
    expect(stale(now.subtract(const Duration(hours: 2))), isFalse);
    expect(stale(now.subtract(const Duration(hours: 12))), isTrue);
    expect(stale(DateTime(2027, 6)), isTrue);
  });

  test('the cache keeps its days and when it was asked', () {
    final cache = ReleaseCache(
      checkedAt: DateTime(2026, 12, 7, 8),
      items: {
        'tv:1': ReleaseInfo(
          date: DateTime(2026, 12, 4),
          season: 2,
          episode: 3,
          next: DateTime(2026, 12, 11),
        ),
      },
    );
    final back = ReleaseCache.parse(cache.encode());
    expect(back.checkedAt, DateTime(2026, 12, 7, 8));
    final info = back.items['tv:1']!;
    expect(info.date, DateTime(2026, 12, 4));
    expect((info.season, info.episode), (2, 3));
    expect(info.next, DateTime(2026, 12, 11));
    expect(back.isStale(DateTime(2026, 12, 7, 19)), isFalse);
    expect(back.isStale(DateTime(2026, 12, 7, 21)), isTrue);
    expect(ReleaseCache.parse('not json').items, isEmpty);
    expect(parseSeen(encodeSeen(['a', 'b'])), {'a', 'b'});
  });

  test('the longest without asking goes first; everyone has a turn', () {
    final games = [for (var i = 0; i < 5; i++) _game('$i')];
    var cache = const ReleaseCache();
    final turns = <List<String>>[];
    for (var round = 0; round < 3; round++) {
      final turn = cache.turnOf(games, ReleaseCache.gameKey, most: 2);
      turns.add([for (final g in turn) g.id]);
      final at = now.add(Duration(hours: 12 * round));
      cache = ReleaseCache.parse(
        ReleaseCache(
          checkedAt: at,
          items: {
            ...cache.items,
            for (final g in turn)
              ReleaseCache.gameKey(g): const ReleaseInfo().asked(at),
          },
        ).encode(),
      );
    }
    expect(turns, [
      ['0', '1'],
      ['2', '3'],
      ['4', '0'],
    ]);
  });

  group('what is to come', () {
    Movie film(
      String id, {
      MovieStatus status = MovieStatus.porVer,
      int? year,
    }) => Movie(
      id: 'tmdb:$id',
      tmdbId: int.parse(id),
      title: 'Película $id',
      year: year,
      status: status,
      addedAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    );

    test('games, films and episodes awaited, by day, from today on', () {
      final list = upcoming(
        games: [
          _game('a'),
          _game('b'),
          _game('c', status: GameStatus.jugando),
          _game('d'),
        ],
        movies: [
          _series('1'),
          _series('2', status: MovieStatus.abandonada),
          film('3'),
          film('4', status: MovieStatus.vista),
        ],
        cache: ReleaseCache(
          items: {
            'g:a': ReleaseInfo(date: DateTime(2027, 12, 31)),
            'g:b': ReleaseInfo(date: DateTime(2026, 12, 7)), // today
            'g:c': ReleaseInfo(date: DateTime(2026, 12, 9)), // being played
            'g:d': ReleaseInfo(date: DateTime(2026, 12, 6)), // out already
            'tv:1': ReleaseInfo(
              date: DateTime(2026, 12, 5),
              next: DateTime(2026, 12, 12),
            ),
            'tv:2': ReleaseInfo(next: DateTime(2026, 12, 12)),
            'tmdb:3': ReleaseInfo(date: DateTime(2026, 12, 10)),
            'tmdb:4': ReleaseInfo(date: DateTime(2026, 12, 10)),
          },
        ),
        now: now,
      );
      expect(list.map((u) => u.id), ['b', 'tmdb:3', 'tv:1', 'a']);
      expect(list.map((u) => u.daysFrom(now)).take(3), [0, 3, 5]);
      // The last day of a year is how the stores say "that year".
      expect(list.map((u) => u.precision), [
        DatePrecision.day,
        DatePrecision.day,
        DatePrecision.day,
        DatePrecision.year,
      ]);
    });

    test('films asked about: to see, and not old ones', () {
      bool ask(Movie m, [DateTime? date]) =>
          isAwaitedFilm(m, date == null ? null : ReleaseInfo(date: date), now);
      expect(ask(film('1', year: 2027)), isTrue);
      expect(ask(film('1')), isTrue);
      expect(ask(film('1', year: 2010)), isFalse);
      expect(ask(film('1', year: 2026), DateTime(2026, 3)), isFalse);
      expect(ask(film('1', status: MovieStatus.vista, year: 2027)), isFalse);
      expect(ask(_series('1')), isFalse);
    });
  });
}
