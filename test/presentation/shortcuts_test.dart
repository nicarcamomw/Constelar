import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/l10n/app_localizations.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/from_outside.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/home/home_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/tonight_sheet.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/state/app_shortcuts_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final at = DateTime(2026, 10);
  final es = lookupAppLocalizations(const Locale('es'));

  test('the icon offers only what there is', () {
    final game = Game(
      id: 'h',
      title: 'Hades',
      status: GameStatus.jugando,
      addedAt: at,
      updatedAt: at,
    );
    expect(
      appShortcuts(es, playing: null, toSee: false).map((s) => s['route']),
      ['/buscar'],
    );
    final all = appShortcuts(es, playing: game, toSee: true);
    expect(all.map((s) => s['route']), ['/juego/h', tonightRoute, '/buscar']);
    expect(all.first['long'], 'Seguir con Hades');
  });

  testWidgets('"¿Qué veo hoy?" turns to Sunny with its pick open, and Buscar '
      'is a tab', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    appRouter.go('/inicio');
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.movies.save(
      Movie(
        id: 'tmdb:3',
        tmdbId: 3,
        title: 'Dune',
        status: MovieStatus.porVer,
        addedAt: at,
        updatedAt: at,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await settle();
    final c = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );

    goFromOutside(c, '/buscar');
    await settle();
    expect(appRouter.state.uri.path, '/buscar');

    goFromOutside(c, tonightRoute);
    await settle();
    expect(c.read(ambienteProvider), Ambiente.sunny);
    expect(find.byType(TonightSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
    appRouter.pop();
    await settle();

    // Its page opened in the app, then asked for from the widget: one page.
    appRouter.push('/pelicula/${Uri.encodeComponent('tv:1396')}');
    await settle();
    goFromOutside(c, '/pelicula/tv:1396');
    await settle();
    appRouter.pop();
    await settle();
    expect(appRouter.state.uri.path, '/inicio');
  });

  testWidgets('a notice for a tab, tapped with a page open, goes to the tab', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    appRouter.go('/inicio');
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await settle();
    appRouter.push('/metas');
    await settle();
    // Pushed on top it was the whole app a second time, over itself: every
    // page broke from there.
    openRoute('/biblioteca');
    await settle();
    expect(tester.takeException(), isNull);
    expect(appRouter.state.uri.path, '/biblioteca');
    expect(appRouter.canPop(), isFalse);
    // Twice on the same page: not a second one on it.
    openRoute('/metas');
    await settle();
    openRoute('/metas');
    await settle();
    appRouter.pop();
    await settle();
    expect(appRouter.state.uri.path, '/biblioteca');
    expect(tester.takeException(), isNull);
  });
}
