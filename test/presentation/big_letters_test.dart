import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

/// Knows one movie, with its cast; nothing else.
class _OneMovie implements MovieSearchService {
  @override
  Future<MovieResult?> movie(int tmdbId, {bool series = false}) async =>
      MovieResult(
        id: tmdbId,
        title: 'Dune',
        cast: const [
          CastMember(id: 1, name: 'Zendaya', character: 'Chani'),
          CastMember(name: 'Sin ficha', character: 'Un papel'),
        ],
      );

  @override
  dynamic noSuchMethod(Invocation i) => throw const SearchNotConfigured();
}

void main() {
  setUpAll(loadLetters);

  for (final (route, seen) in [
    ('/pelicula/tmdb%3A7', 'Zendaya'),
    ('/usurpadores', null),
  ]) {
    testWidgets('$route fits with the biggest letters of the phone', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(412, 900)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final store = MemoryStore();
      await store.prefs.set('language', 'es');
      await store.prefs.set('ambiente', 'sunny');
      Future<void> frames(int n) async {
        for (var i = 0; i < n; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      appRouter.go('/inicio');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...store.overrides,
            movieSearchServiceProvider.overrideWithValue(_OneMovie()),
          ],
          child: const ConstelarApp(),
        ),
      );
      await frames(12);
      appRouter.push(route).ignore();
      await frames(12);
      var found = seen == null;
      for (var i = 0; i < 24; i++) {
        await tester.dragFrom(const Offset(206, 640), const Offset(0, -420));
        await frames(3);
        found = found || find.text(seen!).evaluate().isNotEmpty;
      }
      expect(found, isTrue);
      expect(tester.takeException(), isNull);
      appRouter.go('/inicio');
      await frames(6);
    });
  }
}
