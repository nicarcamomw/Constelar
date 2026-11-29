import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/repositories/seron_repository.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:constelar/presentation/screens/usurpador/usurpador_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

import 'package:constelar/l10n/l10n.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('every Usurpador has its art, a story and a hint', () {
    for (final u in UsurpadorCatalog.all) {
      expect(u.story, isNotEmpty, reason: u.id);
      expect(u.story.every((c) => c.paragraphs.isNotEmpty), isTrue, reason: u.id);
      expect(u.hint, isNotEmpty, reason: u.id);
      expect(UsurpadorCatalog.byId(u.id), same(u));
    }
    expect(UsurpadorCatalog.all.map((u) => u.id).toSet(), hasLength(UsurpadorCatalog.all.length));
  });

  test('the lore never talks about playing (docs/CANON.md)', () {
    final forbidden = RegExp(r'\b(jug\w*|juegos?|partidas?)\b', caseSensitive: false);
    for (final u in UsurpadorCatalog.all) {
      final texts = [
        u.name,
        u.epithet,
        u.hint,
        for (final c in u.story) ...[c.title, ...c.paragraphs],
      ];
      for (final t in texts) {
        expect(forbidden.hasMatch(t), isFalse, reason: '${u.id}: "${forbidden.firstMatch(t)?[0]}" in "$t"');
      }
    }
  });

  Future<void> pump(WidgetTester tester, {required GameStatus status, double hours = 0, bool earned = false}) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 1);
    final store = MemoryStore(
      games: MemoryGameRepository([Game(id: 'a', title: 'Hades', status: status, hours: hours, addedAt: at, updatedAt: at)]),
      trophies: MemoryTrophyRepository([if (earned) EarnedTrophy(id: 'getsumen', earnedAt: at, seenAt: at)]),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: UsurpadorScreen(id: 'getsumen'),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('locked: silhouette, hint and each requirement with its progress', (tester) async {
    await pump(tester, status: GameStatus.jugando, hours: 10); // 120 Seron
    expect(find.text('Usurpador desconocido'), findsOneWidget);
    expect(find.text('Getsumen'), findsNothing);
    await tester.scrollUntilVisible(find.textContaining('capítulos esperan'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text('Junta 3.000 Seron'), findsOneWidget);
    expect(find.text('120 / 3.000'), findsOneWidget);
    expect(find.text('Saca el 100 % de un juego'), findsOneWidget);
    expect(find.text('0 / 1'), findsOneWidget);
  });

  testWidgets('meeting the requirements isn\'t enough until the trophy is earned', (tester) async {
    await pump(tester, status: GameStatus.completo, hours: 400);
    expect(find.text('Usurpador desconocido'), findsOneWidget);
  });

  testWidgets('earned: name, epithet, date and every chapter', (tester) async {
    await pump(tester, status: GameStatus.completo, hours: 400, earned: true);
    expect(find.text('Getsumen'), findsOneWidget);
    expect(find.text('El que cayó en la luna'), findsOneWidget);
    expect(find.textContaining('Trofeo ganado el 1 nov'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('EL CONTROLADOR'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text('EL CONTROLADOR'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('LO QUE QUIERE'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text('LO QUE QUIERE'), findsOneWidget);
  });
}
