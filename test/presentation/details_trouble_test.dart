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

/// TMDB out of reach until [online].
class _Flaky extends DemoMovieSearch {
  _Flaky();

  var online = false;
  var asked = 0;

  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) {
    asked++;
    return online
        ? Future.value(MovieResult(id: tmdbId, title: 'Volvió la señal'))
        : Future.error(const SearchFailed('offline', SearchTrouble.offline));
  }
}

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  Future<_Flaky> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    final tmdb = _Flaky();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          movieSearchServiceProvider.overrideWithValue(tmdb),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);
    appRouter.push('/pelicula/${Uri.encodeComponent('tmdb:990002')}');
    await _settle(tester);
    return tmdb;
  }

  testWidgets('a ficha TMDB can\'t reach says so, and comes once retried', (
    tester,
  ) async {
    final tmdb = await open(tester);
    // Not "gone from your cinema": no internet, and a way to try again.
    expect(find.text('Ya no está en tu cine'), findsNothing);
    expect(find.text('Sin conexión'), findsOneWidget);
    tmdb.online = true;
    await tester.tap(find.text('Reintentar'));
    await _settle(tester);
    expect(find.text('Volvió la señal'), findsWidgets);
    expect(find.text('Sin conexión'), findsNothing);
  });

  testWidgets('a failure from an earlier visit is tried again on opening', (
    tester,
  ) async {
    final tmdb = await open(tester);
    expect(find.text('Sin conexión'), findsOneWidget);
    appRouter.pop();
    await _settle(tester);
    tmdb.online = true;
    final before = tmdb.asked;
    appRouter.push('/pelicula/${Uri.encodeComponent('tmdb:990002')}');
    await _settle(tester);
    expect(tmdb.asked, greaterThan(before));
    expect(find.text('Volvió la señal'), findsWidgets);
  });
}
