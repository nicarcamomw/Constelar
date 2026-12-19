import 'package:fake_async/fake_async.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

void main() {
  late MemoryStore store;
  late ProviderContainer c;

  setUp(() {
    store = MemoryStore();
    c = ProviderContainer(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 17, 21)),
      ],
    );
    addTearDown(c.dispose);
  });

  Movie series({int seen = 3, double? rating}) => Movie(
    id: 'tv:1',
    tmdbId: 1,
    title: 'Una serie',
    isSeries: true,
    episodes: 10,
    episodesSeen: seen,
    rating: rating,
    status: MovieStatus.viendo,
    addedAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  test('two fast "+1" make two episodes, from what the screen saw', () async {
    await store.movies.save(series());
    final actions = c.read(movieActionsProvider);
    // Both tapped before the first was kept.
    await Future.wait([
      actions.stepEpisodes('tv:1', 1),
      actions.stepEpisodes('tv:1', 1),
    ]);
    expect((await store.movies.watch('tv:1').first)!.episodesSeen, 5);

    // Never past the last one, nor under none.
    await Future.wait([
      for (var i = 0; i < 8; i++) actions.stepEpisodes('tv:1', 1),
    ]);
    expect((await store.movies.watch('tv:1').first)!.episodesSeen, 10);
    await Future.wait([
      for (var i = 0; i < 12; i++) actions.stepEpisodes('tv:1', -1),
    ]);
    expect((await store.movies.watch('tv:1').first)!.episodesSeen, 0);
  });

  test('a status picked right after a rating keeps the rating', () async {
    final shown = series();
    await store.movies.save(shown);
    final actions = c.read(movieActionsProvider);
    // Both from the same picture of it, as a screen has between frames.
    await Future.wait([
      actions.rate(shown, 4),
      actions.setStatus(shown, MovieStatus.abandonada),
    ]);
    final kept = (await store.movies.watch('tv:1').first)!;
    expect(kept.rating, 4);
    expect(kept.status, MovieStatus.abandonada);
  });

  test(
    'two fast touches on a title not kept: one title, the last status',
    () async {
      const r = MovieResult(id: 7, title: 'Una película');
      final actions = c.read(movieActionsProvider);
      await Future.wait([
        actions.add(r, MovieStatus.porVer),
        actions.add(r, MovieStatus.vista),
      ]);
      final all = await store.movies.watchAll().first;
      expect(all, hasLength(1));
      expect(all.single.status, MovieStatus.vista);
      expect(all.single.viewings, hasLength(1));
    },
  );

  test('the library is searched once typing pauses; cleared at once', () {
    fakeAsync((async) {
      final q = c.read(movieQueryProvider.notifier);
      q.setSearch('i');
      q.setSearch('in');
      q.setSearch('int');
      expect(c.read(movieQueryProvider).search, '');
      async.elapse(searchPause + const Duration(milliseconds: 1));
      expect(c.read(movieQueryProvider).search, 'int');
      q.setSearch('');
      expect(c.read(movieQueryProvider).search, '');

      final games = c.read(libraryQueryProvider.notifier);
      games.setSearch('hollow');
      expect(c.read(libraryQueryProvider).search, '');
      async.elapse(searchPause + const Duration(milliseconds: 1));
      expect(c.read(libraryQueryProvider).search, 'hollow');
    });
  });
}
