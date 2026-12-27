import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/navigation/progress_host.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late DateTime now;
  setUp(() => now = DateTime(2026, 11, 29, 21));

  Future<MemoryStore> pump(
    WidgetTester tester, {
    required int seron,
    String? seen,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore(
      seron: MemorySeronRepository([
        SeronEntry(
          key: 'x',
          source: SeronSource.mundo,
          amount: seron,
          title: 'x',
          at: now,
        ),
      ]),
      prefs: MemoryPrefsRepository({'seen_standing': ?seen}),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('INICIO')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (_, child) => ProgressHost(router: router, child: child!),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return store;
  }

  testWidgets('the first time it only remembers where the Controller stands', (
    tester,
  ) async {
    final store = await pump(tester, seron: 2400);
    expect(find.text('NUEVO RANGO'), findsNothing);
    expect(find.textContaining('Subiste'), findsNothing);
    expect(await store.prefs.watch('seen_standing').first, '25:viajero');
  });

  testWidgets('a new level is told in a line', (tester) async {
    final store = await pump(tester, seron: 200, seen: '2:controlador');
    expect(find.text('Subiste a Nv. 3'), findsOneWidget);
    expect(find.text('Se encendió un capítulo de la Crónica'), findsOneWidget);
    // The Crónica an arrow away, not a long word button.
    expect(find.byTooltip('Crónica de Constelar'), findsOneWidget);
    expect(await store.prefs.watch('seen_standing').first, '3:controlador');
  });

  testWidgets('another account on the phone hears of its own levels, however '
      'high the last one got', (tester) async {
    final store = await pump(tester, seron: 100, seen: '300:archivista');
    expect(find.textContaining('Subiste'), findsNothing);
    // What CloudSync.clearLocal does with what the last one was told.
    await store.prefs.remove('seen_standing');
    await tester.pump(const Duration(milliseconds: 100));
    Future<void> earn(String key) async {
      await store.seron.weave([
        SeronEntry(
          key: key,
          source: SeronSource.mundo,
          amount: 100,
          title: 'x',
          at: now,
        ),
      ]);
      await tester.pump(const Duration(milliseconds: 600));
    }

    await earn('y'); // Nv. 3: where it stands, only remembered.
    expect(find.textContaining('Subiste'), findsNothing);
    await earn('z');
    expect(find.textContaining('Subiste a Nv.'), findsOneWidget);
  });

  testWidgets('levels reached while another notice shows are told as one, with '
      'the chapter the first of them lit', (tester) async {
    final store = await pump(tester, seron: 100, seen: '2:controlador');
    showGlassSnack(tester.element(find.text('INICIO')), 'Guardado');
    await tester.pump(const Duration(milliseconds: 300));
    for (final key in ['a', 'b', 'c']) {
      await store.seron.weave([
        SeronEntry(
          key: key,
          source: SeronSource.mundo,
          amount: 100,
          title: 'x',
          at: now,
        ),
      ]);
      await tester.pump(const Duration(milliseconds: 100));
    }
    final last = SeronStanding(400).level;
    final told = <String>{};
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      told.addAll([
        for (final t in tester.widgetList<Text>(
          find.textContaining('Subiste a Nv.'),
        ))
          t.data!,
      ]);
      if (i == 40) {
        expect(
          find.text('Se encendió un capítulo de la Crónica'),
          findsOneWidget,
        );
      }
    }
    expect(last, greaterThan(3));
    expect(told, {'Subiste a Nv. $last'});
  });

  testWidgets('a new rank shows the frame it opened, ready to wear', (
    tester,
  ) async {
    final store = await pump(tester, seron: 2400, seen: '24:controlador');
    expect(find.text('NUEVO RANGO'), findsOneWidget);
    expect(find.text('Viajero'), findsOneWidget);
    expect(find.text('Tu rango abrió el marco «Órbita».'), findsOneWidget);
    await tester.tap(find.text('Ponérmelo'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(await store.prefs.watch('avatar_frame').first, 'orbita');
    expect(find.text('NUEVO RANGO'), findsNothing);
  });

  testWidgets('the day turns at midnight, and on coming back from another '
      'day', (tester) async {
    now = DateTime(2026, 11, 29, 23, 59, 30);
    await pump(tester, seron: 20);
    final container = ProviderScope.containerOf(
      tester.element(find.text('INICIO')),
    );
    expect(container.read(todayProvider), DateTime(2026, 11, 29));

    now = DateTime(2026, 11, 30, 0, 0, 1);
    await tester.pump(const Duration(seconds: 32));
    expect(container.read(todayProvider), DateTime(2026, 11, 30));

    // Asleep, its time stands still.
    final life = tester.binding.handleAppLifecycleStateChanged;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      life(s);
    }
    now = DateTime(2026, 12, 2, 9);
    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      life(s);
    }
    await tester.pump();
    expect(container.read(todayProvider), DateTime(2026, 12, 2));
  });
}
