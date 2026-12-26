import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  final now = DateTime(2026, 10, 7, 18); // a Wednesday, out of any season

  Future<void> frames(WidgetTester tester, [int n = 12]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<MemoryStore> open(
    WidgetTester tester, {
    bool empty = false,
    String? tsuki,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    if (tsuki != null) {
      await store.prefs.set(CloudSync.homeKey(Ambiente.tsuki), tsuki);
    }
    if (!empty) {
      for (final (i, s) in [
        GameStatus.jugando,
        GameStatus.jugando,
        GameStatus.pendiente,
      ].indexed) {
        await store.games.save(
          Game(
            id: 'g$i',
            title: 'Mundo $i',
            status: s,
            addedAt: now,
            updatedAt: now.subtract(Duration(days: i)),
          ),
        );
      }
      await store.movies.save(
        Movie(
          id: 'm',
          title: 'Alien',
          status: MovieStatus.porVer,
          addedAt: now,
          updatedAt: now,
        ),
      );
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
        ],
        child: const ConstelarApp(),
      ),
    );
    await frames(tester, 25);
    return store;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  Future<String?> kept(MemoryStore store, Ambiente a) =>
      store.prefs.watch(CloudSync.homeKey(a)).first;

  double y(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  const travesias = 'TRAVESÍAS DE LA SEMANA';
  const latest = 'LO ÚLTIMO';
  const sleeping = 'SERON SIN COSECHAR';

  testWidgets('from the foot of Inicio: a card off, another up, and back as '
      'it came', (tester) async {
    final store = await open(tester);
    expect(y(tester, latest), lessThan(y(tester, travesias)));
    expect(y(tester, travesias), lessThan(y(tester, sleeping)));

    await tester.tap(find.text('Inicio a tu gusto'));
    await frames(tester);
    await tester.tap(find.text('Seron sin cosechar'));
    await frames(tester, 5);
    expect(find.text(sleeping), findsNothing);

    // The Travesías, by their handle, over the worlds at a glance.
    final handles = find.byIcon(Icons.drag_handle_rounded);
    expect(handles, findsNWidgets(9));
    final drag = await tester.startGesture(tester.getCenter(handles.at(5)));
    await tester.pump(const Duration(milliseconds: 200));
    final up =
        tester.getCenter(handles.at(0)).dy -
        tester.getCenter(handles.at(5)).dy -
        20;
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(Offset(0, up / 10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await drag.up();
    await frames(tester);
    expect(
      await kept(store, Ambiente.tsuki),
      'travesias,glance,year,week,memory,metas,now,-sleeping,liked',
    );
    expect(y(tester, travesias), lessThan(y(tester, latest)));
    expect(await kept(store, Ambiente.sunny), isNull, reason: 'its own');

    await tester.tap(find.text('Restablecer'));
    await frames(tester);
    expect(await kept(store, Ambiente.tsuki), '');
    expect(find.text(sleeping), findsOneWidget);
    expect(y(tester, latest), lessThan(y(tester, travesias)));
    await close(tester);
  });

  testWidgets('kept: it opens as it was left, and Ajustes has it too', (
    tester,
  ) async {
    await open(tester, tsuki: '-travesias,sleeping,glance');
    expect(find.text(travesias), findsNothing);
    expect(y(tester, sleeping), lessThan(y(tester, latest)));
    appRouter.go('/inicio/perfil/ajustes');
    await frames(tester, 20);
    await tester.tap(find.text('Qué tarjetas aparecen y en qué orden'));
    await frames(tester);
    expect(
      tester.widget<Switch>(find.byType(Switch).hitTestable().first).value,
      isFalse,
    );
    await close(tester);
  });

  testWidgets('with nothing kept yet, there is nothing to arrange', (
    tester,
  ) async {
    await open(tester, empty: true);
    expect(find.text('Inicio a tu gusto'), findsNothing);
    await close(tester);
  });
}
