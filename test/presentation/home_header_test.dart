import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/usurpador/framed_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  test('the greeting changes at five, at noon and at eight', () {
    expect(
      nextGreetingChange(DateTime(2026, 12, 7, 4, 59)),
      DateTime(2026, 12, 7, 5),
    );
    expect(
      nextGreetingChange(DateTime(2026, 12, 7, 5)),
      DateTime(2026, 12, 7, 12),
    );
    expect(
      nextGreetingChange(DateTime(2026, 12, 31, 21)),
      DateTime(2027, 1, 1, 5),
    );
  });

  testWidgets('left open, Inicio wishes good afternoon once it is noon; the '
      'avatar reads as the way to Perfil', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var now = DateTime(2026, 12, 7, 11, 59, 30);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
        ],
        child: const ConstelarApp(),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Buenos días, Controlador'), findsOneWidget);
    expect(find.bySemanticsLabel('Perfil'), findsWidgets);

    now = DateTime(2026, 12, 7, 12, 0, 2);
    await tester.pump(const Duration(seconds: 31));
    await tester.pump();
    expect(find.text('Buenas tardes, Controlador'), findsOneWidget);
  });

  testWidgets('the avatar on Inicio fills its ring toward the next level', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryStore(
      seron: MemorySeronRepository([
        SeronEntry(
          key: 'horas:1',
          source: SeronSource.horas,
          amount: 40,
          title: 'Un mundo',
          at: DateTime(2026, 12, 6),
        ),
      ]),
    );
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 7, 10)),
        ],
        child: const ConstelarApp(),
      ),
    );
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final ring = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<LevelRingPainter>()
        .single;
    expect(ring.progress, closeTo(0.4, 0.001), reason: '40 of 100 Seron');
    expect(
      find.bySemanticsLabel('Perfil, Nv. 1, 60 para Nv. 2'),
      findsOneWidget,
    );
  });
}
