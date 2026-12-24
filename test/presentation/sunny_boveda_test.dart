import 'package:constelar/core/theme/ambient_palette.dart';
import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/entities/boveda.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/boveda/boveda_screen.dart';
import 'package:constelar/presentation/screens/boveda/bovedas_screen.dart';
import 'package:constelar/presentation/screens/boveda/public_bovedas_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_detail_screen.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

final _now = DateTime(2026, 11, 30, 12);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> frames(WidgetTester tester, [int n = 12]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pump(
    WidgetTester tester,
    MemoryStore store,
    String at, {
    Ambiente ambiente = Ambiente.sunny,
    MemoryCloudStore? cloud,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(
          path: '/pelicula/:id',
          builder: (_, s) => cloud == null
              ? MovieDetailScreen(
                  id: Uri.decodeComponent(s.pathParameters['id']!),
                )
              : Text('ficha ${s.pathParameters['id']}'),
        ),
        GoRoute(path: '/bovedas', builder: (_, _) => const BovedasScreen()),
        GoRoute(
          path: '/boveda/:id',
          builder: (_, s) => BovedaScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/bovedas/publicas',
          builder: (_, _) => const PublicBovedasScreen(),
        ),
        GoRoute(
          path: '/bovedas/publicas/:id',
          builder: (_, s) => PublicBovedaScreen(id: s.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => _now),
          if (cloud != null) cloudStoreProvider.overrideWithValue(cloud),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (_, child) =>
              AmbientScope(ambiente: ambiente, child: child!),
        ),
      ),
    );
    await frames(tester);
  }

  testWidgets("a movie is kept in a Bóveda of Sunny's: Tsuki's aren't offered "
      'nor listed with it', (tester) async {
    final store = MemoryStore();
    await store.movies.save(
      Movie(
        id: 'm',
        title: 'Dune',
        status: MovieStatus.porVer,
        addedAt: _now,
        updatedAt: _now,
      ),
    );
    await store.bovedas.save(
      Boveda(id: 'b1', name: 'De juegos', createdAt: _now, updatedAt: _now),
    );
    await pump(tester, store, '/pelicula/m');

    final keep = find.text('Guardar en bóveda');
    await tester.scrollUntilVisible(
      keep,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(keep);
    await frames(tester, 3);
    await tester.tap(keep);
    await frames(tester);
    expect(find.text('De juegos'), findsNothing);
    await tester.enterText(find.byType(TextField).last, 'De noche');
    await tester.tap(find.text('Crear'));
    await frames(tester);
    final made = (await store.bovedas.watchAll().first).firstWhere(
      (b) => b.name == 'De noche',
    );
    expect(made.isSunny, isTrue);
    expect(made.gameIds, ['m']);
    expect(made.id, matches(RegExp(r'^[a-z0-9]+$')), reason: 'the rules ask');

    await tester.tap(find.text('Tus bóvedas'));
    await frames(tester);
    expect(find.text('De juegos'), findsNothing);
    expect(find.text('1 título'), findsOneWidget);
    await tester.tap(find.text('De noche'));
    await frames(tester);
    expect(find.text('Dune'), findsOneWidget);
    expect(find.text('1 título'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  Future<MemoryCloudStore> open() async {
    final cloud = MemoryCloudStore();
    await cloud.writePublic({
      'u1_b1': {
        'name': 'De juegos',
        'count': 1,
        'games': [
          {'title': 'Silksong', 'coverUrl': null, 'igdbId': 1},
        ],
        'updatedAt': 1,
      },
      'u1_sunnyb2': {
        'name': 'De cine',
        'ambiente': 'sunny',
        'count': 1,
        'games': [
          {'title': 'Tronos', 'coverUrl': null, 'tmdbId': 1399, 'series': true},
        ],
        'updatedAt': 2,
      },
    });
    return cloud;
  }

  testWidgets("in Sunny, the open ones are Sunny's, and lead to the ficha", (
    tester,
  ) async {
    await pump(tester, MemoryStore(), '/bovedas/publicas', cloud: await open());
    expect(find.text('De juegos'), findsNothing);
    await tester.tap(find.text('De cine'));
    await frames(tester);
    await tester.tap(find.text('Tronos').last);
    await frames(tester);
    expect(find.text('ficha tv:1399'), findsOneWidget);
  });

  testWidgets("in Tsuki, only Tsuki's", (tester) async {
    await pump(
      tester,
      MemoryStore(),
      '/bovedas/publicas',
      ambiente: Ambiente.tsuki,
      cloud: await open(),
    );
    expect(find.text('De juegos'), findsOneWidget);
    expect(find.text('De cine'), findsNothing);
  });
}
