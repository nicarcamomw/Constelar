import 'package:constelar/data/remote/game_search_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a phone without internet reads as offline, not as a broken search', () {
    for (final e in [
      "ClientException with SocketException: Failed host lookup: 'x'",
      'SocketException: Network is unreachable (OS Error: errno = 101)',
      'ClientException: Connection failed',
    ]) {
      expect(SearchFailed.network(e).trouble, SearchTrouble.offline, reason: e);
    }
    expect(
      SearchFailed.network('ClientException: Connection reset by peer').trouble,
      SearchTrouble.server,
    );
    expect(const SearchFailed('http 500').trouble, SearchTrouble.server);
  });
}
