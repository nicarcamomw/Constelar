import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/boveda/public_bovedas_screen.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('anyone sees the open Bóvedas, and steps into one', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final cloud = MemoryCloudStore();
    await cloud.writePublic({
      'u1_b1': {
        'ownerUid': 'u1',
        'ownerName': 'Nico',
        'ownerAvatar': 'kitsune',
        'name': 'Metroidvanias de noche',
        'count': 2,
        'games': [
          {'title': 'Hollow Knight', 'coverUrl': null, 'igdbId': null},
          {'title': 'Silksong', 'coverUrl': null, 'igdbId': null},
        ],
        'updatedAt': DateTime(2026, 11, 30).millisecondsSinceEpoch,
      },
    });
    final router = GoRouter(
      initialLocation: '/bovedas/publicas',
      routes: [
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
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...MemoryStore().overrides,
          cloudStoreProvider.overrideWithValue(cloud),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 30)),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Bóvedas públicas'), findsOneWidget);
    expect(find.text('de Nico'), findsOneWidget);
    expect(find.text('2 mundos'), findsOneWidget);

    await tester.tap(find.text('Metroidvanias de noche'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Silksong'), findsWidgets);
    expect(find.text('de Nico · 2 mundos'), findsOneWidget);
  });

  Future<void> open(
    WidgetTester tester,
    MemoryCloudStore cloud,
    String at,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...MemoryStore().overrides,
          cloudStoreProvider.overrideWithValue(cloud),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            initialLocation: at,
            routes: [
              GoRoute(
                path: '/bovedas/publicas/:id',
                builder: (_, s) =>
                    PublicBovedaScreen(id: s.pathParameters['id']!),
              ),
              GoRoute(
                path: '/juego/igdb/:id',
                builder: (_, s) => Text('ficha ${s.pathParameters['id']}'),
              ),
            ],
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('a world in one opens its page at once', (tester) async {
    final cloud = MemoryCloudStore();
    await cloud.writePublic({
      'u1_b1': {
        'ownerUid': 'u1',
        'name': 'Noche',
        'count': 1,
        'games': [
          {'title': 'Silksong', 'coverUrl': null, 'igdbId': 115289},
        ],
        'updatedAt': 0,
      },
    });
    await open(tester, cloud, '/bovedas/publicas/u1_b1');
    await tester.tap(find.text('Silksong').first);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('ficha 115289'), findsOneWidget);
  });

  testWidgets('with no connection it is not said to be gone: it is asked for '
      'again with a tap', (tester) async {
    final cloud = _Offline();
    await cloud.writePublic({
      'u1_b1': {
        'ownerUid': 'u1',
        'name': 'Noche',
        'count': 1,
        'games': [
          {'title': 'Silksong', 'coverUrl': null, 'igdbId': 115289},
        ],
        'updatedAt': 0,
      },
    });
    await open(tester, cloud, '/bovedas/publicas/u1_b1');
    expect(find.text('Esto ya no está en Constelar'), findsNothing);
    cloud.online = true;
    final retry = find.text('No se pudieron cargar. Toca para reintentar.');
    expect(retry, findsOneWidget);
    await tester.tap(retry);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Silksong'), findsWidgets);
  });

  testWidgets('one no longer public says so', (tester) async {
    await open(tester, MemoryCloudStore(), '/bovedas/publicas/u1_b1');
    expect(find.text('Esto ya no está en Constelar'), findsOneWidget);
  });
}

class _Offline extends MemoryCloudStore {
  var online = false;

  @override
  Future<Map<String, Map<String, Object?>>> readPublic({int limit = 100}) =>
      online
      ? super.readPublic(limit: limit)
      : Future.error(StateError('no signal'));
}
