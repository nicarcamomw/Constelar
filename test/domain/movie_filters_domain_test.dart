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
}
