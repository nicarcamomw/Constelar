import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/l10n/app_localizations.dart';
import 'package:constelar/presentation/widgets/import/respaldo_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('saves the library to a file and brings it back on another '
      'phone, after asking', (tester) async {
    final first = MemoryStore();
    await first.games.save(
      Game(
        id: 'g1',
        title: 'Estrella Lejana',
        status: GameStatus.pendiente,
        addedAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 10, 1),
      ),
    );
    String? saved;
    Future<void> pumpOn(MemoryStore store) => tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: store.overrides,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: RespaldoCard(
                share: (text, _) async => saved = text,
                pick: () async => saved,
              ),
            ),
          ),
        ),
      ),
    );

    await pumpOn(first);
    await tester.tap(find.text('Guardar respaldo'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(saved, contains('Estrella Lejana'));

    final second = MemoryStore();
    await pumpOn(second);
    await tester.tap(find.text('Recuperar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Recuperar este respaldo?'), findsOneWidget);
    await tester.tap(find.text('Recuperar').last);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Respaldo recuperado'), findsOneWidget);
    expect(
      (await second.games.watchAll().first).single.title,
      'Estrella Lejana',
    );
    await tester.pump(const Duration(seconds: 10));
  });
}
