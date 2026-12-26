import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/lore/cronica.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/screens/cronica/cronica_screen.dart';
import 'package:constelar/presentation/screens/profile/profile_screen.dart';
import 'package:constelar/presentation/state/greeting_providers.dart';
import 'package:constelar/presentation/state/lore_providers.dart';
import 'package:constelar/presentation/widgets/lore/seron_script.dart';
import 'package:constelar/presentation/widgets/sky/moon_phase.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/usurpador/framed_avatar.dart';
import 'package:constelar/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  test('the hour is looked at again on the hour, and only then', () {
    expect(
      nextHourTurn(DateTime(2026, 12, 10, 4, 59)),
      DateTime(2026, 12, 10, 5),
    );
    expect(nextHourTurn(DateTime(2026, 12, 10, 5)), DateTime(2026, 12, 10, 6));
    expect(
      nextHourTurn(DateTime(2026, 12, 10, 18, 59)),
      DateTime(2026, 12, 10, 19),
    );
    expect(nextHourTurn(DateTime(2026, 12, 31, 23)), DateTime(2027, 1, 1));
    expect(
      hourTurnOf(DateTime(2026, 12, 10, 20)),
      hourTurnOf(DateTime(2026, 12, 10, 20, 59)),
    );
    expect(
      hourTurnOf(DateTime(2026, 12, 10, 19, 59)),
      isNot(hourTurnOf(DateTime(2026, 12, 10, 20))),
    );
    expect(
      hourTurnOf(DateTime(2026, 12, 10, 23, 59)),
      isNot(hourTurnOf(DateTime(2026, 12, 11, 0, 1))),
    );
  });

  testWidgets('Inicio left open greets the night when it comes', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 10, 19, 59, 58);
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
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    Finder greets(String g) => find.textContaining(g, findRichText: true);
    expect(greets('Buenas tardes'), findsOneWidget);
    expect(greets('Buenas tardes, Controlador'), findsOneWidget);

    // Two seconds later it's night: no tap, no rebuild asked for.
    now = DateTime(2026, 12, 10, 20, 0, 1);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(greets('Buenas noches'), findsOneWidget);
    expect(greets('Buenas tardes'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  Future<void> greetAt(
    WidgetTester tester,
    DateTime now, {
    String? firstDay,
  }) async {
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    if (firstDay != null) await store.prefs.set(firstDayKey, firstDay);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
        ],
        child: const ConstelarApp(),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  }

  Finder greets(String g) => find.textContaining(g, findRichText: true);

  testWidgets('past midnight, the Controller is greeted as still up', (
    tester,
  ) async {
    await greetAt(tester, DateTime(2026, 12, 4, 1, 30));
    expect(greets('Trasnochando, Controlador'), findsOneWidget);
    expect(greets('Buenas noches'), findsNothing);
    await leave(tester);
  });

  testWidgets('a year after the first day, Inicio remembers it', (
    tester,
  ) async {
    await greetAt(
      tester,
      DateTime(2026, 12, 4, 10),
      firstDay: DateTime(2025, 12, 4).toIso8601String(),
    );
    expect(greets('Un año en Constelar, Controlador'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('the first day is kept the first time Inicio opens', (
    tester,
  ) async {
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 4, 10)),
        ],
        child: const ConstelarApp(),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      await store.prefs.watch(firstDayKey).first,
      DateTime(2026, 12, 4).toIso8601String(),
    );
    expect(greets('Buenos días, Controlador'), findsOneWidget);
    await leave(tester);
  });

  testWidgets(
    'the avatar in the header opens Perfil, which tells what the 面 waits for',
    (tester) async {
      final store = MemoryStore();
      await store.prefs.set('language', 'es');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...store.overrides,
            clockProvider.overrideWithValue(() => DateTime(2026, 12, 10, 9)),
          ],
          child: const ConstelarApp(),
        ),
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      const noFace =
          'Sin rostro aún: el primer Usurpador ganado le dará el suyo.';
      expect(find.byType(ProfileScreen), findsNothing);
      expect(find.text(noFace), findsNothing, reason: 'never on Inicio');
      await tester.tap(find.byType(FramedAvatar).first);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(
        appRouter.routerDelegate.currentConfiguration.uri.path,
        '/inicio/perfil',
      );
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text(noFace), findsOneWidget, reason: 'no face earned yet');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    },
  );

  test('the Moon: new at a known new moon, full half a month later', () {
    double off(double p) => (p > 0.5 ? 1 - p : p);
    expect(off(moonPhase(DateTime.utc(2000, 1, 6, 18, 14))), lessThan(0.01));
    // 13 Dec 2023 was a new moon, 27 Dec 2023 a full one.
    expect(off(moonPhase(DateTime.utc(2023, 12, 13, 0, 32))), lessThan(0.02));
    expect(
      (moonPhase(DateTime.utc(2023, 12, 27, 0, 33)) - 0.5).abs(),
      lessThan(0.02),
    );
  });

  test('the true name is drawn once, at the very end of the Crónica', () {
    final marks = [
      for (final c in Cronica.chapters)
        for (final p in c.chapter.paragraphs)
          if (p == Cronica.trueNameMark) c.index,
    ];
    expect(marks, [Cronica.chapters.length - 1]);
  });

  testWidgets('a Controller at the last rank is greeted as Usurpador', (
    tester,
  ) async {
    final store = MemoryStore(
      seron: MemorySeronRepository([
        SeronEntry(
          key: 'x',
          source: SeronSource.mundo,
          amount: SeronStanding.levelStart(Rank.usurpador.level),
          title: 'x',
          at: DateTime(2026, 11, 1),
        ),
      ]),
    );
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 10, 9)),
        ],
        child: const ConstelarApp(),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      find.textContaining('Buenos días, Usurpador', findRichText: true),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('once the true name is known, "Usurpador" slips now and then', (
    tester,
  ) async {
    final store = MemoryStore(
      seron: MemorySeronRepository([
        SeronEntry(
          key: 'x',
          source: SeronSource.mundo,
          amount: SeronStanding.levelStart(Rank.usurpador.level),
          title: 'x',
          at: DateTime(2026, 11, 1),
        ),
      ]),
    );
    await store.prefs.set('language', 'es');
    await store.prefs.set('lore_nombre_verdadero', '2026-12-01');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 10, 9)),
        ],
        child: const ConstelarApp(),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final slip = find.byType(SlippingName);
    expect(slip, findsOneWidget);
    Finder drawn() =>
        find.descendant(of: slip, matching: find.byType(SeronName));
    expect(drawn(), findsNothing);

    // The first slip comes within ten seconds: the name drawn, then gone.
    var seen = false;
    for (var i = 0; i < 140 && !seen; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      seen = drawn().evaluate().isNotEmpty;
    }
    expect(seen, isTrue);
    await tester.pump(SlippingName.duration);
    await tester.pump(const Duration(milliseconds: 100));
    expect(drawn(), findsNothing);
    expect(
      find.descendant(of: slip, matching: find.text('Usurpador')),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('the last chapter marks the true name known once it is seen', (
    tester,
  ) async {
    final store = MemoryStore(
      seron: MemorySeronRepository([
        SeronEntry(
          key: 'x',
          source: SeronSource.mundo,
          amount: SeronStanding.levelStart(Cronica.finalLevel),
          title: 'x',
          at: DateTime(2026, 11, 1),
        ),
      ]),
    );
    await store.prefs.set('language', 'es');
    late WidgetRef probe;
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
        child: MaterialApp(
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Consumer(
            builder: (context, ref, _) {
              probe = ref;
              ref.watch(trueNameKnownProvider);
              return CronicaChapterScreen(index: Cronica.chapters.length - 1);
            },
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    // Built further down, not seen yet.
    expect(probe.read(trueNameKnownProvider), isFalse);
    await tester.scrollUntilVisible(
      find.byType(SeronName),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(probe.read(trueNameKnownProvider), isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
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
