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
}
