import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/repositories/seron_repository.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/sunny/pared_screen.dart';
import 'package:constelar/presentation/widgets/lore/white_wall.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<MemoryStore> pump(
    WidgetTester tester, {
    required int solen,
    int seron = 0,
    String start = '/pared',
    Map<String, String> prefs = const {},
    List<String> earned = const [],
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
        for (final (source, amount) in [
          (SeronSource.solenVista, solen),
          (SeronSource.mundo, seron),
        ])
          if (amount > 0)
            SeronEntry(
              key: source.name,
              source: source,
              amount: amount,
              title: 'x',
              at: DateTime(2026, 11, 1),
            ),
      ]),
      trophies: MemoryTrophyRepository([
        for (final id in earned)
          EarnedTrophy(
            id: id,
            earnedAt: DateTime(2026, 11, 1),
            seenAt: DateTime(2026, 11, 1),
          ),
      ]),
    );
    for (final MapEntry(:key, :value) in prefs.entries) {
      await store.prefs.set(key, value);
    }
    final router = GoRouter(
      initialLocation: start,
      routes: [
        GoRoute(path: '/pared', builder: (_, _) => const ParedScreen()),
        GoRoute(
          path: '/pared/:i',
          builder: (_, s) =>
              ParedChapterScreen(index: int.parse(s.pathParameters['i']!)),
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
    await wait(tester);
    return store;
  }

  Finder scrollable() => find.byType(Scrollable).first;

  testWidgets("Sunny's level lights the wall, not Tsuki's", (tester) async {
    await pump(tester, solen: 100, seron: 50000); // Nv. 2 in Sunny
    expect(find.text('2 de 30 capítulos iluminados'), findsOneWidget);
    // On the wall, the first one; and in its tome.
    expect(find.text('La pared blanca'), findsNWidgets(3));
    expect(find.text('Sentarse a mirar'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Se ilumina en el Nv. 8 de Sunny'),
      200,
      scrollable: scrollable(),
    );
  });

  testWidgets('read to the end, the wall goes on from the next one', (
    tester,
  ) async {
    final store = await pump(tester, solen: 100);
    await tester.tap(find.text('Sentarse a mirar'));
    await wait(tester);
    expect(find.text('TOMO I · CAPÍTULO 1'), findsOneWidget);
    expect(await store.prefs.watch('pared_vistos').first, isNull);
    await tester.scrollUntilVisible(
      find.text('Siguiente capítulo'),
      400,
      scrollable: scrollable(),
    );
    await wait(tester);
    expect(await store.prefs.watch('pared_vistos').first, '1');
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await wait(tester);
    expect(find.text('Seguir mirando'), findsOneWidget);
    expect(find.text('TOMO I · CAPÍTULO 2'), findsOneWidget);
  });

  testWidgets('the newest one read first leaves those skipped unread', (
    tester,
  ) async {
    final store = await pump(
      tester,
      solen: SeronStanding.levelStart(30),
      start: '/pared/3',
      prefs: {'pared_vistos': '1'},
    );
    await tester.scrollUntilVisible(
      find.text('Capítulo anterior'),
      400,
      scrollable: scrollable(),
    );
    await wait(tester);
    expect(await store.prefs.watch('pared_vistos').first, '1+3');
  });

  testWidgets('an old chapter read again does not take the reading back', (
    tester,
  ) async {
    final store = await pump(
      tester,
      solen: 100,
      start: '/pared/0',
      prefs: {'pared_vistos': '2'},
    );
    await tester.scrollUntilVisible(
      find.text('Siguiente capítulo'),
      400,
      scrollable: scrollable(),
    );
    await wait(tester);
    expect(await store.prefs.watch('pared_vistos').first, '2');
  });

  testWidgets('all of what is lit was read: the last one, to watch again', (
    tester,
  ) async {
    await pump(tester, solen: 100, prefs: {'pared_vistos': '2'});
    expect(find.text('TOMO I · CAPÍTULO 2'), findsOneWidget);
    expect(find.text('Volver a mirar'), findsOneWidget);
  });

  testWidgets('the light goes down and stays down', (tester) async {
    final store = await pump(tester, solen: 0, start: '/pared/0');
    WallSheet sheet() => tester.widget<WallSheet>(find.byType(WallSheet));
    expect(sheet().dim, isFalse);
    await tester.tap(find.byTooltip('Bajar la luz'));
    await wait(tester);
    expect(sheet().dim, isTrue);
    expect(await store.prefs.watch('pared_en_penumbra').first, '1');
    expect(find.byTooltip('Subir la luz'), findsOneWidget);
  });

  testWidgets('a dark chapter tells nothing but when it lights', (
    tester,
  ) async {
    final store = await pump(tester, solen: 0, start: '/pared/29');
    expect(find.text('???'), findsOneWidget);
    expect(find.text('Se ilumina en el Nv. 1000 de Sunny'), findsOneWidget);
    expect(find.text('La piedra del medio'), findsNothing);
    expect(await store.prefs.watch('pared_vistos').first, isNull);
  });

  testWidgets('at the top the stone in the middle is taken, and the last '
      'chapter leads to transcending', (tester) async {
    final top = SeronStanding.levelStart(1000);
    await pump(tester, solen: top);
    final meadow = tester.widget<WallMeadow>(find.byType(WallMeadow));
    expect(meadow.middle, isTrue);
    expect(meadow.seated, WallMeadow.maxSeated);
  });

  testWidgets('a chapter leads to whose story goes on from it, if earned', (
    tester,
  ) async {
    // Chapter 7: Kaida and Aurelia; only one of them is here.
    await pump(
      tester,
      solen: SeronStanding.levelStart(100),
      start: '/pared/6',
      earned: ['kaida', 'midas'],
    );
    await tester.scrollUntilVisible(
      find.text('Siguiente capítulo'),
      400,
      scrollable: scrollable(),
    );
    expect(find.text('Kaida'), findsOneWidget);
    expect(find.text('Aurelia'), findsNothing);
    expect(find.text('Midas'), findsNothing);
  });

  testWidgets('the night the wall is black there is no light to turn up', (
    tester,
  ) async {
    await pump(
      tester,
      solen: SeronStanding.levelStart(1000),
      start: '/pared/24',
    );
    expect(tester.widget<WallSheet>(find.byType(WallSheet)).dim, isTrue);
    expect(find.byTooltip('Subir la luz'), findsNothing);
  });
}
