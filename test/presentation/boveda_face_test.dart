import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/boveda.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/boveda/boveda_screen.dart';
import 'package:constelar/presentation/state/boveda_providers.dart';
import 'package:constelar/presentation/widgets/boveda/boveda_pieces.dart';
import 'package:constelar/presentation/widgets/pressable.dart';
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

  testWidgets('a Bóveda gets its words, its cover and its order', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore(
      games: MemoryGameRepository([game('Ori'), game('Hades'), game('Gris')]),
    );
    final container = ProviderContainer(overrides: store.overrides);
    addTearDown(container.dispose);
    final actions = container.read(bovedaActionsProvider);
    final b = await actions.create('Lluvia');
    for (final id in ['Ori', 'Hades', 'Gris']) {
      await actions.toggle(b, id);
    }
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
    Future<void> frames() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await frames();
    }

    await frames();
    Boveda now() => container.read(bovedaProvider(b.id))!;
    List<String> shown() => [
      for (final i in container.read(bovedaItemsProvider(b.id))) i.id,
    ];
    expect(shown(), ['Gris', 'Hades', 'Ori']);

    await tap(find.text('Añadir descripción'));
    await tester.enterText(find.byType(TextField).last, ' Para la lluvia ');
    await tap(find.text('Guardar'));
    expect((now().name, now().note), ('Lluvia', 'Para la lluvia'));
    expect(find.text('Para la lluvia'), findsOneWidget);
    expect(find.text('Añadir descripción'), findsNothing);

    await tap(find.byTooltip('Más opciones'));
    await tap(find.text('Elegir portada'));
    await tap(
      find
          .descendant(
            of: find.byType(GridView),
            matching: find.byType(Pressable),
          )
          .last,
    );
    expect(now().coverId, 'Ori');
    expect(
      tester.widget<BovedaHeader>(find.byType(BovedaHeader)).face?.id,
      'Ori',
    );

    // The last one up to the top.
    await tap(find.byTooltip('Más opciones'));
    await tap(find.text('Ordenar'));
    final handles = find.byIcon(Icons.drag_handle_rounded);
    final finger = await tester.startGesture(tester.getCenter(handles.at(2)));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await finger.up();
    await frames();
    expect(shown(), ['Ori', 'Gris', 'Hades']);
    // A new one still goes in at the top.
    await actions.toggle(now(), 'nuevo');
    await frames();
    expect(now().gameIds.last, 'nuevo');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
