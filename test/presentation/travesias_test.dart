import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/travesias/travesia.dart';
import 'package:constelar/presentation/navigation/progress_host.dart';
import 'package:constelar/presentation/screens/travesias/travesias_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

import 'package:constelar/l10n/l10n.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final now = DateTime(2026, 11, 25, 21); // a Wednesday
  final hades = Game(
    id: 'hades',
    title: 'Hades',
    status: GameStatus.jugando,
    genres: const ['Roguelike'],
    addedAt: DateTime(2026, 10, 1),
    updatedAt: DateTime(2026, 10, 1),
  );

  Future<void> frames(WidgetTester tester, [int n = 10]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<MemoryStore> pump(
    WidgetTester tester, {
    List<Movie> movies = const [],
    Ambiente ambiente = Ambiente.tsuki,
    DateTime? at,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore(games: MemoryGameRepository([hades]));
    await meetTheFirstOfSunny(store);
    for (final m in movies) {
      await store.movies.save(m);
    }
    await store.prefs.set('ambiente', ambiente.name);
    final router = GoRouter(
      initialLocation: '/travesias',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('INICIO')),
        ),
        GoRoute(path: '/travesias', builder: (_, _) => const TravesiasScreen()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => at ?? now),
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
    await frames(tester);
    return store;
  }

  testWidgets('the week and the month are planned on their own', (
    tester,
  ) async {
    final store = await pump(tester);
    final all = await store.travesias.watchAll().first;
    expect(all.map((t) => t.id).toSet(), {
      'S2026-11-23:0', 'S2026-11-23:1', 'S2026-11-23:2', //
      'M2026-11:0', 'M2026-11:1', 'M2026-11:2',
    });
    expect(find.text('ESTA SEMANA'), findsOneWidget);
    expect(find.text('Quedan 5 días'), findsOneWidget);
    expect(find.text('La semana larga'), findsOneWidget);
    expect(
      find.text('Cielo de Roguelike'),
      findsOneWidget,
      reason: 'the genre of what is being played',
    );
  });

  testWidgets('adding the hours completes it, pays once and says so', (
    tester,
  ) async {
    final store = await pump(tester);
    await store.games.save(hades.copyWith(hours: 6, updatedAt: now));
    await frames(tester);

    expect(find.text('Cumplida'), findsOneWidget);
    expect(
      find.text('Travesía cumplida · La semana larga · +175 Seron'),
      findsOneWidget,
    );
    final ledger = await store.seron.watchEntries().first;
    expect(
      ledger
          .where((e) => e.source == SeronSource.travesia)
          .map((e) => e.amount),
      [175],
    );

    // More hours: nothing more for the same Travesía.
    await store.games.save(hades.copyWith(hours: 9, updatedAt: now));
    await frames(tester);
    final again = await store.seron.watchEntries().first;
    expect(again.where((e) => e.source == SeronSource.travesia), hasLength(1));
    final week = (await store.travesias.watchAll().first).firstWhere(
      (t) => t.id == 'S2026-11-23:0',
    );
    expect(week.completedAt, now);
    expect(week.seenAt, now);
  });

  final alien = Movie(
    id: 'alien',
    title: 'Alien',
    status: MovieStatus.porVer,
    year: 1979,
    runtime: 117,
    genres: const ['terror'],
    addedAt: DateTime(2026, 10, 1),
    updatedAt: DateTime(2026, 10, 1),
  );

  testWidgets('Sunny has its own, once it holds something, paid in Solen', (
    tester,
  ) async {
    final store = await pump(tester, movies: [alien], ambiente: Ambiente.sunny);
    final all = await store.travesias.watchAll().first;
    expect(all, hasLength(12));
    expect(all.where((t) => t.isSunny), hasLength(6));
    expect(find.text('Cartelera de la semana'), findsOneWidget);
    expect(find.text('La que esperaba'), findsOneWidget);
    expect(find.text('La semana larga'), findsNothing, reason: "Tsuki's");

    await store.movies.save(alien.withStatus(MovieStatus.vista, now));
    // One night, all three: the one kept, the classic and the month's genre.
    // Each is told in its turn, with the levels they pay for in between:
    // those that light a chapter of the white wall stay longer.
    final told = <String>{};
    for (var i = 0; i < 240 && told.length < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      told.addAll([
        for (final t in tester.widgetList<Text>(
          find.textContaining('Travesía cumplida'),
        ))
          t.data!,
      ]);
    }
    expect(told, {
      'Travesía cumplida · La que esperaba · +250 Solen',
      'Travesía cumplida · Luz antigua · +500 Solen',
      'Travesía cumplida · Luz de Terror · +600 Solen',
    });
    final ledger = await store.seron.watchEntries().first;
    final paid = [
      for (final e in ledger)
        if (e.source == SeronSource.solenTravesia) e.amount,
    ]..sort();
    expect(paid, [250, 500, 600]);
    expect(ledger.where((e) => e.source == SeronSource.travesia), isEmpty);
  });

  testWidgets('in Tsuki, only Tsuki\'s are seen', (tester) async {
    await pump(tester, movies: [alien]);
    expect(find.text('La semana larga'), findsOneWidget);
    expect(find.text('Cartelera de la semana'), findsNothing);
  });

  testWidgets('what is still to win on top, less as they are crossed', (
    tester,
  ) async {
    final store = await pump(tester);
    int toWin(List<Travesia> all) =>
        all.where((t) => !t.isDone).fold(0, (sum, t) => sum + t.reward);
    final before = toWin(await store.travesias.watchAll().first);
    expect(find.text('POR GANAR'), findsOneWidget);
    expect(find.text('+${formatSeron(before)}'), findsOneWidget);
    expect(find.text('0 de 6 cumplidas'), findsOneWidget);

    await store.games.save(hades.copyWith(hours: 6, updatedAt: now));
    await frames(tester);
    expect(find.text('1 de 6 cumplidas'), findsOneWidget);
    expect(find.text('+${formatSeron(before - 175)}'), findsOneWidget);
  });

  testWidgets('what closes first goes first', (tester) async {
    await pump(tester, at: DateTime(2026, 12, 30, 12));
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('ESTE MES'), lessThan(y('AÑO NUEVO')));
    expect(y('AÑO NUEVO'), lessThan(y('ESTA SEMANA')));
  });

  testWidgets('at Christmas each world opens one more, paid once', (
    tester,
  ) async {
    final eve = DateTime(2026, 12, 24, 20);
    final store = await pump(
      tester,
      movies: [alien],
      ambiente: Ambiente.sunny,
      at: eve,
    );
    Future<Travesia> christmas() async =>
        (await store.travesias.watchAll().first).firstWhere(
          (t) => t.id == 'sunny:F2026-christmas:0',
        );
    expect((await christmas()).isDone, isFalse);
    expect(find.text('NAVIDAD'), findsOneWidget);
    expect(find.text('Cine en familia'), findsOneWidget);
    expect(find.text('Vacaciones en la luna'), findsNothing);

    for (final (i, title) in ['Elf', 'Klaus'].indexed) {
      await store.movies.save(
        Movie(
          id: title,
          title: title,
          status: MovieStatus.vista,
          viewings: [DateTime(2026, 12, 5 + i)],
          genres: const ['familia'],
          addedAt: DateTime(2026, 12, 5 + i),
          updatedAt: eve,
        ),
      );
    }
    await frames(tester, 20);
    expect((await christmas()).completedAt, eve);
    final paid = (await store.seron.watchEntries().first).where(
      (e) => e.key == 'travesia:sunny:F2026-christmas:0',
    );
    expect(paid.map((e) => (e.source, e.amount)), [
      (SeronSource.solenTravesia, 500),
    ]);
  });
}
