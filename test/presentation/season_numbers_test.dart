import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// An anime as TMDB has some of them: season two opens with episode 5.
class _Anime extends DemoMovieSearch {
  const _Anime();

  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) async =>
      const MovieResult(
        id: 37854,
        title: 'El barco',
        isSeries: true,
        seasons: 2,
        episodes: 8,
        seasonList: [
          SeasonInfo(number: 1, episodes: 4),
          SeasonInfo(number: 2, episodes: 4),
        ],
      );

  @override
  Future<List<EpisodeInfo>> season(int tmdbId, int number) async => [
    for (var i = 1; i <= 4; i++)
      EpisodeInfo(
        number: (number - 1) * 4 + i,
        name: 'Capítulo ${(number - 1) * 4 + i}',
      ),
  ];
}

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  testWidgets('episodes numbered on from the season before count by their '
      'place in theirs', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          movieSearchServiceProvider.overrideWithValue(const _Anime()),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);
    appRouter.push('/pelicula/${Uri.encodeComponent('tv:37854')}');
    await _settle(tester);

    Future<void> show(Finder f) async {
      await tester.scrollUntilVisible(
        f,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
      await _settle(tester, 3);
    }

    final second = find.bySemanticsLabel(RegExp('^T2'));
    await show(second.first);
    await tester.tap(second.first);
    await _settle(tester);
    final sixth = find.text('Capítulo 6');
    await show(sixth);
    await tester.tap(sixth);
    await _settle(tester, 6);
    expect((await store.movies.watch('tv:37854').first)!.episodesSeen, 6);
    // And back off it, one fewer.
    await tester.tap(sixth);
    await _settle(tester, 6);
    expect((await store.movies.watch('tv:37854').first)!.episodesSeen, 5);
  });
}
