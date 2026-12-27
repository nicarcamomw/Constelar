import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/lore/cronica.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/cronica/cronica_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pump(
    WidgetTester tester, {
    required int seron,
    String start = '/cronica',
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // The screen says that size too: the page's margins go by it.
    tester.view
      ..physicalSize = const Size(412, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryStore(
      seron: MemorySeronRepository([
        SeronEntry(
          key: 'x',
          source: SeronSource.mundo,
          amount: seron,
          title: 'x',
          at: DateTime(2026, 11, 1),
        ),
      ]),
    );
    final router = GoRouter(
      initialLocation: start,
      routes: [
        GoRoute(path: '/cronica', builder: (_, _) => const CronicaScreen()),
        GoRoute(
          path: '/cronica/:i',
          builder: (_, s) =>
              CronicaChapterScreen(index: int.parse(s.pathParameters['i']!)),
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

  testWidgets('read to its end, the Crónica goes on from the next one', (
    tester,
  ) async {
    await pump(tester, seron: 100); // Nv. 2: two chapters
    expect(find.textContaining('SEGUIR LEYENDO'), findsNothing);
    await tester.tap(find.text(Cronica.chapters.first.chapter.title));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    await tester.scrollUntilVisible(
      find.text('Siguiente capítulo'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('SEGUIR LEYENDO · CAPÍTULO 2'), findsOneWidget);
  });

  testWidgets('level 2 lights two chapters; the third says when it lights', (
    tester,
  ) async {
    await pump(tester, seron: 100); // Nv. 2
    expect(find.text('2 de 60 capítulos encendidos'), findsOneWidget);
    expect(find.text('Los vitrales de Sora'), findsOneWidget);
    expect(find.text('El nacimiento de Constelar'), findsOneWidget);
    expect(find.text('Se enciende en Nv. 3'), findsOneWidget);
  });

  testWidgets('a chapter reads whole, and leads to the next one that is lit', (
    tester,
  ) async {
    await pump(tester, seron: 100, start: '/cronica/0');
    expect(find.text('TOMO I · CAPÍTULO 1'), findsOneWidget);
    expect(find.text('Los vitrales de Sora'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Siguiente capítulo'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Siguiente capítulo'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('El nacimiento de Constelar'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Se enciende en Nv. 3'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Siguiente capítulo'),
      findsNothing,
      reason: 'chapter 3 is still dark at Nv. 2',
    );
  });
}
