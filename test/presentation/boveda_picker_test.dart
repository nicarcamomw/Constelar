import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/boveda.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/boveda/boveda_screen.dart';
import 'package:constelar/presentation/state/boveda_providers.dart';
import 'package:constelar/presentation/widgets/boveda/boveda_pieces.dart';
import 'package:constelar/presentation/widgets/gone_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  final t = DateTime(2026, 11);

  Game game(String title) => Game(
    id: title,
    title: title,
    status: GameStatus.jugando,
    addedAt: t,
    updatedAt: t,
  );

  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('a Bóveda is filled, and emptied, from inside', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore(
      games: MemoryGameRepository([game('Ori'), game('Hades'), game('Ōkami')]),
    );
    final container = ProviderContainer(overrides: store.overrides);
    addTearDown(container.dispose);
    final b = await container.read(bovedaActionsProvider).create('Favoritos');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BovedaScreen(id: b.id),
        ),
      ),
    );
    await frames(tester);
    Set<String> kept() => container.read(bovedaProvider(b.id))!.gameIds.toSet();

    await tester.tap(find.text('Añadir'));
    await frames(tester);
    // One right after the other, before the first is told back.
    await tester.tap(find.widgetWithText(BovedaRow, 'Ori'));
    await tester.tap(find.widgetWithText(BovedaRow, 'Hades'));
    await frames(tester);
    expect(kept(), {'Ori', 'Hades'});
    await tester.tap(find.widgetWithText(BovedaRow, 'Ori'));
    await frames(tester);
    expect(kept(), {'Hades'});

    await tester.enterText(find.byType(TextField), 'oka');
    await frames(tester);
    expect(find.byType(BovedaRow), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzz');
    await frames(tester);
    expect(
      find.text('No hay nada con ese nombre en tu biblioteca.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Listo'));
    await frames(tester);
    expect(find.byType(BovedaCell), findsOneWidget);
  });

  test('a public Bóveda with odd fields leaves them out, not the list', () {
    final b = PublicBoveda.fromDoc('x', {
      'name': 'Rara',
      'updatedAt': 5,
      'count': 'muchos',
      'ownerName': 7,
      'games': [
        {'title': 'A', 'coverUrl': 'https://otro.example/a.jpg', 'igdbId': 'z'},
        {
          'title': 'B',
          'coverUrl': 'https://images.igdb.com/igdb/image/upload/a.jpg',
        },
        {'title': 3},
        'nada',
      ],
    })!;
    expect(b.count, 2);
    expect(b.ownerName, isNull);
    expect(b.worlds.first.coverUrl, isNull);
    expect(b.worlds.first.igdbId, isNull);
    expect(b.worlds.last.coverUrl, startsWith('https://images.igdb.com/'));
    expect(
      PublicBoveda.fromDoc('x', {'name': 'R', 'updatedAt': 1, 'games': 'no'}),
      isNotNull,
    );
    expect(
      PublicBoveda.fromDoc('x', {'name': 'R', 'updatedAt': double.nan}),
      isNull,
    );
  });

  testWidgets('a link to nowhere says so, with the way back', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: MemoryStore().overrides,
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: appRouter,
        ),
      ),
    );
    appRouter.go('/no-existe');
    await frames(tester);
    expect(find.byType(GonePage), findsOneWidget);
    await tester.tap(find.byTooltip('Volver'));
    await tester.pump();
    expect(appRouter.state.uri.path, '/inicio');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
