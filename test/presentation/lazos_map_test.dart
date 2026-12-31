import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/repositories/seron_repository.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/cronica/duelo_screen.dart';
import 'package:constelar/presentation/screens/cronica/hermandad_screen.dart';
import 'package:constelar/presentation/screens/cronica/lazos_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pump(
    WidgetTester tester,
    String start, {
    int level = 1,
    List<String> earned = const [],
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 1);
    final store = MemoryStore(
      seron: MemorySeronRepository([
        SeronEntry(
          key: 'x',
          source: SeronSource.mundo,
          amount: SeronStanding.levelStart(level),
          title: 'x',
          at: at,
        ),
      ]),
      trophies: MemoryTrophyRepository([
        for (final id in earned) EarnedTrophy(id: id, earnedAt: at, seenAt: at),
      ]),
    );
    final router = GoRouter(
      initialLocation: start,
      routes: [
        GoRoute(path: '/lazos', builder: (_, _) => const LazosScreen()),
        GoRoute(
          path: '/duelo/:id',
          builder: (_, s) => DueloScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/hermandad/:id',
          builder: (_, s) => HermandadScreen(id: s.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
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
  }

  testWidgets(
    'the map names only who has been earned, and tells what ties them',
    (tester) async {
      await pump(tester, '/lazos', earned: ['kaelen', 'vespera']);
      expect(find.text('Kaelen'), findsOneWidget);
      expect(find.text('Vespera'), findsOneWidget);
      expect(find.text('Valthor'), findsNothing);
      expect(find.text('?'), findsNWidgets(38));

      await tester.tap(find.text('Kaelen'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('El tejado'), findsOneWidget);
      expect(find.text('Pertenece a Tsuki'), findsOneWidget);
      expect(find.text('Dos sombras en un tejado'), findsOneWidget);
    },
  );

  testWidgets(
    'a duel the Crónica tells waits for its chapter, winner and all',
    (tester) async {
      const both = ['valthor', 'ignis_vrak'];
      await pump(tester, '/duelo/el-mismo-fuego', earned: both);
      expect(find.textContaining('capítulo 33'), findsOneWidget);
      expect(find.text('GANÓ IGNIS-VRAK'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await pump(tester, '/duelo/el-mismo-fuego', earned: both, level: 400);
      expect(find.text('GANÓ IGNIS-VRAK'), findsOneWidget);
    },
  );

  testWidgets('a duel with one missing never names the other', (tester) async {
    await pump(tester, '/duelo/el-mismo-fuego', earned: ['valthor']);
    expect(find.textContaining('Ignis'), findsNothing);
    expect(find.text('Se abre al ganar a un Usurpador SSR'), findsOneWidget);
  });

  testWidgets('a brotherhood says how many are missing, then reads', (
    tester,
  ) async {
    await pump(
      tester,
      '/hermandad/las-mascaras-de-zorro',
      earned: ['kitsune', 'tatsu', 'lilith'],
    );
    expect(find.text('Falta 1 Usurpador'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pump(
      tester,
      '/hermandad/las-mascaras-de-zorro',
      earned: ['kitsune', 'tatsu', 'lilith', 'thanatos'],
    );
    expect(find.text('«Para el que falta», dijo.'), findsOneWidget);
  });
}
