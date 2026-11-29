import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/repositories/seron_repository.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/cronica/lazo_screen.dart';
import 'package:constelar/presentation/screens/cronica/transcend_screen.dart';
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
    int seron = 0,
    List<String> earned = const [],
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 1);
    final store = MemoryStore(
      seron: MemorySeronRepository([
        if (seron > 0)
          SeronEntry(
            key: 'x',
            source: SeronSource.mundo,
            amount: seron,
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
        GoRoute(
          path: '/lazo/:id',
          builder: (_, s) => LazoScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/trascender',
          builder: (_, _) => const TranscendScreen(),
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
    'a Lazo stays closed until both are earned, and never names the missing one',
    (tester) async {
      await pump(tester, '/lazo/el-tejado', earned: ['kaelen']);
      expect(find.text('???'), findsOneWidget);
      expect(find.text('Se abre al ganar a un Usurpador R'), findsOneWidget);
      expect(find.textContaining('Vespera'), findsNothing);
    },
  );

  testWidgets('with both, the Lazo reads', (tester) async {
    await pump(tester, '/lazo/el-tejado', earned: ['kaelen', 'vespera']);
    expect(find.text('El tejado'), findsOneWidget);
    expect(find.text('Kaelen y Vespera'), findsOneWidget);
  });

  testWidgets('transcending opens at Nv. 100', (tester) async {
    await pump(tester, '/trascender', seron: SeronStanding.levelStart(42));
    expect(find.text('Se abre en Nv. 100. Estás en Nv. 42.'), findsOneWidget);
    expect(find.text('Solicitar mi transformación'), findsNothing);

    await pump(tester, '/trascender', seron: SeronStanding.levelStart(100));
    expect(find.text('Solicitar mi transformación'), findsOneWidget);
  });
}
