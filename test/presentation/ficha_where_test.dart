import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

class _Tmdb extends DemoMovieSearch {
  const _Tmdb();

  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) async =>
      MovieResult(
        id: tmdbId,
        title: 'Aurora',
        genres: const ['drama', 'misterio'],
        summary: 'Una señal en la nieve.',
        cast: const [CastMember(name: 'Ana Prieto')],
        watch: const WatchOptions(
          region: 'CL',
          stream: [WatchProvider(name: 'Netflix')],
        ),
      );
}

Future<void> _settle(WidgetTester tester, [int frames = 16]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  Future<void> open(WidgetTester tester, MovieStatus status) async {
    // Tall: the whole page at once.
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 3200);
    addTearDown(tester.view.reset);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    await store.movies.save(
      Movie(
        id: 'tmdb:7',
        tmdbId: 7,
        title: 'Aurora',
        status: status,
        addedAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          movieSearchServiceProvider.overrideWithValue(const _Tmdb()),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);
    appRouter.push('/pelicula/${Uri.encodeComponent('tmdb:7')}');
    await _settle(tester, 30);
  }

  double at(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text).first).dy;

  testWidgets('not seen yet, where to watch it comes right under what it is '
      'about; its genres are pills', (tester) async {
    await open(tester, MovieStatus.porVer);
    expect(at(tester, 'DÓNDE VERLA'), greaterThan(at(tester, 'RESUMEN')));
    expect(at(tester, 'DÓNDE VERLA'), lessThan(at(tester, 'TU RESEÑA')));
    // Each on its own, not a line of words.
    expect(find.text('Drama'), findsOneWidget);
    expect(find.text('Misterio'), findsOneWidget);

    // Seen from here, nothing moves from under the finger.
    final before = at(tester, 'DÓNDE VERLA') - at(tester, 'RESUMEN');
    await tester.tap(find.text('Vista').first);
    await _settle(tester, 20);
    expect(find.text('DÓNDE VERLA'), findsOneWidget);
    expect(at(tester, 'DÓNDE VERLA') - at(tester, 'RESUMEN'), before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('seen already, what the Controller keeps of it goes first', (
    tester,
  ) async {
    await open(tester, MovieStatus.vista);
    expect(at(tester, 'DÓNDE VERLA'), greaterThan(at(tester, 'TU RESEÑA')));
    expect(at(tester, 'DÓNDE VERLA'), lessThan(at(tester, 'REPARTO')));
  });
}
