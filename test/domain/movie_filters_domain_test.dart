import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'a plan of a service is that service; a channel inside another is not',
    () {
      expect(sameService('Netflix', 'Netflix'), isTrue);
      expect(sameService('Netflix Standard with Ads', 'Netflix'), isTrue);
      expect(sameService('Max', 'Max'), isTrue);
      expect(sameService('Max Amazon Channel', 'Max'), isFalse);
      expect(sameService('Mubi', 'Max'), isFalse);
      expect(sameService('Apple TV Plus', 'Apple TV'), isFalse);
      expect(sameService('Apple TV Plus', 'Apple TV Plus'), isTrue);
      expect(sameService('Paramount Plus Premium', 'Paramount Plus'), isTrue);
    },
  );

  test('several services: any of them, the same filter in any order', () {
    const nf = Streamer(id: 8, name: 'Netflix');
    const pv = Streamer(id: 119, name: 'Prime Video');
    final f = MovieFilters(streamers: {pv, nf});
    expect(f.toQuery()['provider'], '8|119');
    expect(f.count, 1);
    expect(f, MovieFilters(streamers: {nf, pv}));
    expect(f.copyWith(streamers: const {}).isEmpty, isTrue);
  });

  test('what fits in an evening: a filter like the others', () {
    const short = MovieFilters(short: true), games = GameFilters(short: true);
    expect((short.isEmpty, short.count), (false, 1));
    expect((games.isEmpty, games.count), (false, 1));
    expect(short, isNot(const MovieFilters()));
    expect(games, isNot(const GameFilters()));
    expect(short.copyWith(short: false), const MovieFilters());
    expect(games.copyWith(short: false), const GameFilters());
    MovieResult lasting(int? minutes, {bool series = false}) =>
        MovieResult(id: 1, title: 'x', runtime: minutes, isSeries: series);
    expect(short.admits(lasting(100), 2026), isTrue);
    expect(short.admits(lasting(101), 2026), isFalse);
    expect(short.admits(lasting(null), 2026), isFalse);
    expect(short.admits(lasting(45, series: true), 2026), isFalse);
    GameResult taking(double? h) => GameResult(
      id: 1,
      name: 'x',
      timeToBeat: h == null ? null : TimeToBeat(main: h),
    );
    expect(games.admits(taking(5), nowYear: 2026), isTrue);
    expect(games.admits(taking(12), nowYear: 2026), isFalse);
    expect(games.admits(taking(null), nowYear: 2026), isFalse);
  });
}
