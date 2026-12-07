import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Two pages of this week's; the second fails the first time.
class _Flaky extends DemoMovieSearch {
  _Flaky();
  var failed = false;

  @override
  Future<ResultPage<MovieResult>> trending({bool? series, int page = 1}) async {
    if (page == 2 && !failed) {
      failed = true;
      throw const SearchFailed('timeout');
    }
    return ResultPage(
      [MovieResult(id: page, title: 'P$page')],
      page: page,
      totalPages: 2,
    );
  }
}

void main() {
  test(
    'a list goes on page by page; a failed page can be asked again',
    () async {
      final c = ProviderContainer(
        overrides: [movieSearchServiceProvider.overrideWithValue(_Flaky())],
      );
      addTearDown(c.dispose);
      final feed = c.read(movieFeedProvider);
      final sub = c.listen(movieFeedPagesProvider(feed), (_, _) {});
      expect(sub.read().loading, isTrue);
      await pumpEventQueue();
      expect(sub.read().items.map((m) => m.title), ['P1']);
      expect(sub.read().hasMore, isTrue);

      final pages = c.read(movieFeedPagesProvider(feed).notifier);
      pages.more();
      expect(sub.read().loading, isTrue);
      await pumpEventQueue();
      expect(sub.read().error, isA<SearchFailed>());
      expect(sub.read().items, hasLength(1), reason: 'what came stays');

      pages.retry();
      await pumpEventQueue();
      expect(sub.read().items.map((m) => m.title), ['P1', 'P2']);
      expect(sub.read().done, isTrue);
      pages.more(); // nothing more to ask
      expect(sub.read().loading, isFalse);
    },
  );

  test(
    'typing waits for a pause; a genre picked filters the words too',
    () async {
      final c = ProviderContainer(
        overrides: [movieSearchServiceProvider.overrideWithValue(_Flaky())],
      );
      addTearDown(c.dispose);
      c.read(movieExploreGenreProvider.notifier).set('terror');
      expect(c.read(movieFeedProvider).genre, 'terror');
      c.read(movieSearchKindProvider.notifier).set(SearchKind.series);
      expect(
        c.read(movieFeedProvider).genre,
        isNull,
        reason: 'no series terror',
      );
      c.read(movieSearchKindProvider.notifier).set(SearchKind.movies);
      expect(c.read(movieFeedProvider).series, isFalse);

      c.read(movieSearchTextProvider.notifier).set('nolan');
      expect(c.read(movieFeedProvider).query, '');
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(c.read(movieFeedProvider).query, 'nolan');
      expect(c.read(movieFeedProvider).genre, 'terror');
      expect(
        c.read(movieFeedProvider).filtered,
        isTrue,
        reason: 'words + genre',
      );
      c.read(movieSearchTextProvider.notifier).set('n');
      expect(c.read(movieFeedProvider).query, '', reason: 'too short: at once');
      expect(c.read(movieFeedProvider).genre, 'terror');
      expect(
        c.read(movieFeedProvider).filtered,
        isFalse,
        reason: 'genre alone',
      );
    },
  );
}
