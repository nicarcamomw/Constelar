import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/presentation/navigation/progress_host.dart';
import 'package:constelar/presentation/screens/usurpador/trophy_reveal_screen.dart';
import 'package:constelar/presentation/screens/usurpador/usurpador_screen.dart';
import 'package:constelar/presentation/screens/usurpador/usurpadores_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/usurpador/usurpador_visuals.dart'
    show Floating, RarityBadge, UsurpadorFigure;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/memory_store.dart';

import 'package:constelar/l10n/l10n.dart';

void main() {
  setUpAll(loadLetters);

  final now = DateTime(2026, 11, 29, 21);

  Future<MemoryStore> pump(
    WidgetTester tester,
    List<Game> games, {
    Future<void> Function(MemoryStore)? before,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore(games: MemoryGameRepository(games));
    await before?.call(store);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('INICIO'))),
        ),
        GoRoute(
          path: '/trofeo/:id',
          builder: (_, s) => TrophyRevealScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/usurpador/:id',
          builder: (_, s) => UsurpadorScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/usurpadores',
          builder: (_, _) => const UsurpadoresScreen(),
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
    await tester.pump();
    return store;
  }

  Game world(GameStatus status, double hours) => Game(
    id: 'elden',
    title: 'Elden Ring',
    status: status,
    hours: hours,
    addedAt: now,
    updatedAt: now,
  );

  testWidgets('on a short phone the figure stands over its name, clear of it', (
    tester,
  ) async {
    await pump(tester, [world(GameStatus.terminado, 0)]);
    for (final size in const [Size(320, 640), Size(412, 900)]) {
      await tester.binding.setSurfaceSize(size);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.byType(UsurpadorFigure).first).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(RarityBadge)).top + 8),
        reason: '$size',
      );
    }
  });

  testWidgets('the new face can be worn from its reveal', (tester) async {
    // Celes is earned, seen and worn; Kael arrives.
    final store = await pump(
      tester,
      [world(GameStatus.terminado, 0)],
      before: (store) async {
        await store.trophies.earn('celes', DateTime(2026, 11, 20));
        await store.trophies.markSeen('celes', DateTime(2026, 11, 20));
        await store.prefs.set('avatar', 'celes');
      },
    );
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Kael'), findsOneWidget);
    expect(find.text('Es tu retrato'), findsNothing);

    await tester.tap(find.text('Usar como retrato'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(await store.prefs.watch('avatar').first, 'kael');
    expect(find.text('Es tu retrato'), findsOneWidget);
    expect(find.text('Usar como retrato'), findsNothing);
  });

  testWidgets('the library\'s Seron reaches the ledger on its own', (
    tester,
  ) async {
    final store = await pump(tester, [world(GameStatus.jugando, 10)]);
    await tester.pump(const Duration(milliseconds: 100));
    final entries = await store.seron.watchEntries().first;
    expect(entries.fold(0, (s, e) => s + e.amount), SeronRules.added + 100);
    expect(find.text('INICIO'), findsOneWidget);
    expect(
      find.byType(TrophyRevealScreen),
      findsNothing,
      reason: 'not enough for anyone, Kael included',
    );
  });

  testWidgets('earning a Usurpador reveals it once, and it stays earned', (
    tester,
  ) async {
    // 520 Seron and one star: Kael (500 + a star), and nobody else yet.
    final store = await pump(tester, [world(GameStatus.terminado, 0)]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TrophyRevealScreen), findsOneWidget);

    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('NUEVO USURPADOR'), findsOneWidget);
    expect(find.text('Kael'), findsOneWidget);

    final trophies = await store.trophies.watchAll().first;
    expect(trophies.single.id, 'kael');
    expect(trophies.single.earnedAt, now);
    expect(
      trophies.single.seenAt,
      now,
      reason: 'shown, so it won\'t show again',
    );

    await tester.tap(find.text('Leer su historia'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(TrophyRevealScreen), findsNothing);
    expect(find.byType(UsurpadorScreen), findsOneWidget);
    expect(find.text('la Tejedora de Datos'), findsOneWidget);

    // Deleting the world takes nothing back.
    await store.games.delete('elden');
    await tester.pump(const Duration(milliseconds: 100));
    expect((await store.trophies.watchAll().first).single.id, 'kael');
    expect(find.text('la Tejedora de Datos'), findsOneWidget);
  });

  testWidgets('after the phone is emptied for another account, one already '
      'told is told again, and one from a newer version is left unseen', (
    tester,
  ) async {
    Future<void> wait() async {
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    final store = await pump(
      tester,
      [world(GameStatus.terminado, 0)],
      before: (store) =>
          store.trophies.earn('de_una_version_nueva', DateTime(2026, 11, 20)),
    );
    await wait();
    expect(find.text('Kael'), findsOneWidget);
    expect(find.textContaining('en la vitrina'), findsNothing);
    await tester.tap(find.text('Después'));
    await wait();
    expect(find.byType(TrophyRevealScreen), findsNothing);
    final unknown = (await store.trophies.watchAll().first).singleWhere(
      (t) => t.id == 'de_una_version_nueva',
    );
    expect(unknown.seenAt, isNull);

    await store.games.clearAll();
    await store.seron.clearAll();
    await store.trophies.clearAll();
    await wait();
    await store.games.save(world(GameStatus.terminado, 0));
    await wait();
    expect(find.text('Kael'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('many at once, "Después": home, with no reveal after another, '
      'and all of them in the trophy case', (tester) async {
    final store = await pump(tester, [world(GameStatus.completo, 300)]);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final earned = await store.trophies.watchAll().first;
    expect(earned.length, greaterThan(2));

    await tester.tap(find.text('Después'));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(TrophyRevealScreen).evaluate().length, lessThan(2));
    }
    expect(find.byType(TrophyRevealScreen), findsNothing);
    expect(find.text('INICIO'), findsOneWidget);
    expect(
      (await store.trophies.watchAll().first).every((t) => t.seenAt != null),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets(
    'many at once: one reveal, and the rest seen together in the trophy case',
    (tester) async {
      // 3.820 Seron, one 100 % and 300 hours: several R and SR at once.
      final store = await pump(tester, [world(GameStatus.completo, 300)]);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final earned = await store.trophies.watchAll().first;
      expect(earned.length, greaterThan(2));
      expect(
        find.text('Ver los otros ${earned.length - 1} en la vitrina'),
        findsOneWidget,
      );

      await tester.tap(
        find.text('Ver los otros ${earned.length - 1} en la vitrina'),
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(
        find.byType(TrophyRevealScreen),
        findsNothing,
        reason: 'no reveal queue left',
      );
      expect(find.byType(UsurpadoresScreen), findsOneWidget);
      expect(
        (await store.trophies.watchAll().first).every((t) => t.seenAt != null),
        isTrue,
      );

      // Leaving the vitrina goes home, with no reveal hidden under it.
      GoRouter.of(tester.element(find.byType(UsurpadoresScreen))).pop();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(TrophyRevealScreen), findsNothing);
      expect(find.text('INICIO'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets('without motion the trophy is there, and nothing turns', (
    tester,
  ) async {
    Future<void> show(Widget page) => tester.pumpWidget(
      ProviderScope(
        overrides: MemoryStore(games: MemoryGameRepository(const [])).overrides,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: page,
        ),
      ),
    );
    await show(const Floating(child: SizedBox.square(dimension: 10)));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await show(const TrophyRevealScreen(id: 'celes'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  /// Kael earned with a level, and what was told of it.
  Future<(MemoryStore, GoRouter)> withLevel(WidgetTester tester) async {
    final store = await pump(tester, [
      world(GameStatus.terminado, 0),
    ], before: (store) => store.prefs.set('seen_standing', '2:controlador'));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final router = GoRouter.of(tester.element(find.text('Kael')));
    return (store, router);
  }

  Finder level() => find.textContaining('Subiste a Nv.');

  testWidgets('a level reached with it is told after, not over it', (
    tester,
  ) async {
    await withLevel(tester);
    expect(find.text('Kael'), findsOneWidget);
    expect(level(), findsNothing);
    await tester.tap(find.text('Después'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('INICIO'), findsOneWidget);
    expect(level(), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('taken elsewhere from outside, the notices go on', (
    tester,
  ) async {
    final (_, router) = await withLevel(tester);
    router.go('/');
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('INICIO'), findsOneWidget);
    expect(level(), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });
}
