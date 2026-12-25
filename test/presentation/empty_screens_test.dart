import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/boveda_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// Every screen with nothing to show says why, and has a way out that works.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  final now = DateTime(2026, 10, 7, 18);
  late VoidCallback leave;

  Future<void> frames(WidgetTester tester, [int n = 14]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<ProviderContainer> open(
    WidgetTester tester,
    String at, {
    bool sunny = false,
    bool kept = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    if (sunny) await store.prefs.set('ambiente', 'sunny');
    if (kept) {
      await store.games.save(
        Game(
          id: 'g',
          title: 'Hades',
          status: GameStatus.jugando,
          addedAt: now,
          updatedAt: now,
        ),
      );
      await store.movies.save(
        Movie(
          id: 'm',
          title: 'Alien',
          status: MovieStatus.porVer,
          addedAt: now,
          updatedAt: now,
        ),
      );
    }
    final container = ProviderContainer(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => now),
      ],
    );
    // Before the test's own check that no timer is left.
    leave = container.dispose;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ConstelarApp(),
      ),
    );
    await frames(tester);
    appRouter.go(at);
    await frames(tester, 20);
    return container;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    leave();
    await tester.pump(const Duration(seconds: 3));
  }

  String place() => appRouter.routerDelegate.currentConfiguration.uri.path;

  testWidgets('Tsuki\'s library: filters off, or the words out to Buscar', (
    tester,
  ) async {
    final c = await open(tester, '/biblioteca', kept: true);
    c.read(libraryQueryProvider.notifier).setOwnedOnly(true);
    await frames(tester);
    expect(find.text('Ningún mundo por aquí'), findsOneWidget);
    expect(find.text('Buscar en todo el catálogo'), findsNothing);
    await tester.tap(find.text('Limpiar filtros'));
    await frames(tester);
    expect(find.text('Ningún mundo por aquí'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'zzzz');
    await frames(tester);
    expect(find.text('Limpiar filtros'), findsNothing);
    await tester.tap(find.text('Buscar en todo el catálogo'));
    await frames(tester);
    expect(place(), '/buscar');
    expect(c.read(searchTextProvider), 'zzzz');
    expect(find.widgetWithText(TextField, 'zzzz'), findsWidgets);
    await close(tester);
  });

  testWidgets('Sunny\'s library, the same', (tester) async {
    final c = await open(tester, '/biblioteca', sunny: true, kept: true);
    c.read(movieQueryProvider.notifier).setSeries(true);
    await frames(tester);
    expect(find.text('Nada con estos filtros'), findsOneWidget);
    await tester.tap(find.text('Limpiar filtros'));
    await frames(tester);
    expect(find.text('Nada con estos filtros'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'zzzz');
    await frames(tester);
    expect(find.text('Nada por aquí'), findsOneWidget);
    await tester.tap(find.text('Buscar en todo el catálogo'));
    await frames(tester);
    expect(place(), '/buscar');
    expect(c.read(movieSearchTextProvider), 'zzzz');
    await close(tester);
  });

  for (final sunny in [false, true]) {
    final world = sunny ? 'Sunny' : 'Tsuki';
    final add = sunny ? 'Buscar películas y series' : 'Añadir mi primer mundo';

    testWidgets('a dark sky over $world leads to its first light', (
      tester,
    ) async {
      await open(tester, sunny ? '/cielo-sunny' : '/cielo', sunny: sunny);
      await tester.tap(find.text(add));
      await frames(tester);
      expect(place(), '/buscar');
      await close(tester);
    });

    testWidgets('something kept and nothing lit in $world: to the library', (
      tester,
    ) async {
      await open(
        tester,
        sunny ? '/cielo-sunny' : '/cielo',
        sunny: sunny,
        kept: true,
      );
      expect(find.text(add), findsNothing);
      await tester.tap(find.text('Biblioteca').last);
      await frames(tester);
      expect(place(), '/biblioteca');
      await close(tester);
    });

    testWidgets('an empty Bóveda in $world: Añadir, and with an empty library '
        'on to Buscar', (tester) async {
      final c = await open(tester, '/inicio', sunny: sunny);
      final b = await c
          .read(bovedaActionsProvider)
          .create(
            'Favoritos',
            ambiente: sunny ? Ambiente.sunny : Ambiente.tsuki,
          );
      appRouter.go('/boveda/${b.id}');
      await frames(tester, 20);
      await tester.tap(find.text('Añadir'));
      await frames(tester);
      await tester.tap(find.text('Buscar').last);
      await frames(tester);
      expect(place(), '/buscar');
      await close(tester);
    });
  }

  testWidgets('Travesías with nothing planned say how they begin', (
    tester,
  ) async {
    await open(tester, '/travesias', sunny: true);
    expect(
      find.text('Los caminos se abren cuando guardas algo.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Buscar').last);
    await frames(tester);
    expect(place(), '/buscar');
    await close(tester);
  });
}
