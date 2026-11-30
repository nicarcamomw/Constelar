import 'dart:io';

import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/repositories/seron_repository.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:constelar/domain/usurpadores/requirement.dart';
import 'package:constelar/domain/usurpadores/usurpador.dart';
import 'package:constelar/presentation/screens/usurpador/usurpador_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

import 'package:constelar/l10n/l10n.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('every Usurpador has its art, its face and a hint; a story, when written, has its paragraphs', () {
    for (final u in UsurpadorCatalog.all) {
      expect(File(u.art).existsSync(), isTrue, reason: u.art);
      expect(File(u.portrait).existsSync(), isTrue, reason: u.portrait);
      expect(
        u.story.every((c) => c.paragraphs.isNotEmpty),
        isTrue,
        reason: u.id,
      );
      expect(u.hint, isNotEmpty, reason: u.id);
      expect(UsurpadorCatalog.byId(u.id), same(u));
    }
    expect(
      UsurpadorCatalog.all.map((u) => u.id).toSet(),
      hasLength(UsurpadorCatalog.all.length),
    );
  });

  test('the lore never talks about playing (docs/CANON.md)', () {
    final forbidden = RegExp(
      r'\b(jug\w*|juegos?|partidas?)\b',
      caseSensitive: false,
    );
    for (final u in UsurpadorCatalog.all) {
      final texts = [
        u.name,
        u.epithet,
        u.hint,
        for (final c in u.story) ...[c.title, ...c.paragraphs],
      ];
      for (final t in texts) {
        expect(
          forbidden.hasMatch(t),
          isFalse,
          reason: '${u.id}: "${forbidden.firstMatch(t)?[0]}" in "$t"',
        );
      }
    }
  });

  Future<void> pump(
    WidgetTester tester, {
    required GameStatus status,
    double hours = 0,
    bool earned = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 1);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'a',
          title: 'Hades',
          status: status,
          hours: hours,
          addedAt: at,
          updatedAt: at,
        ),
      ]),
      trophies: MemoryTrophyRepository([
        if (earned) EarnedTrophy(id: 'celes', earnedAt: at, seenAt: at),
      ]),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: UsurpadorScreen(id: 'celes'),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets(
    'locked: silhouette, hint and each requirement with its progress',
    (tester) async {
      await pump(tester, status: GameStatus.jugando, hours: 10); // 120 Seron
      expect(find.text('Usurpador desconocido'), findsOneWidget);
      expect(find.text('Celes'), findsNothing);
      await tester.scrollUntilVisible(
        find.textContaining('capítulos esperan'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Junta 8.000 Seron'), findsOneWidget);
      expect(find.text('120 / 8.000'), findsOneWidget);
      expect(find.text('Saca el 100 % de un juego'), findsOneWidget);
      expect(find.text('0 / 1'), findsOneWidget);
    },
  );

  testWidgets(
    'meeting the requirements isn\'t enough until the trophy is earned',
    (tester) async {
      await pump(tester, status: GameStatus.completo, hours: 900);
      expect(find.text('Usurpador desconocido'), findsOneWidget);
    },
  );

  testWidgets('earned: name, epithet, date and every chapter', (tester) async {
    await pump(tester, status: GameStatus.completo, hours: 900, earned: true);
    expect(find.text('Celes'), findsOneWidget);
    expect(find.text('el corrompido'), findsOneWidget);
    expect(find.textContaining('Trofeo ganado el 1 nov'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('EL CONTROLADOR'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('EL CONTROLADOR'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('LO QUE QUIERE'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('LO QUE QUIERE'), findsOneWidget);
  });

  testWidgets('every Usurpador now has a story: Akane, earned, shows hers', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 1);
    final store = MemoryStore(
      trophies: MemoryTrophyRepository([
        EarnedTrophy(id: 'akane', earnedAt: at, seenAt: at),
      ]),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const UsurpadorScreen(id: 'akane'),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Akane'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('LA ÚLTIMA CARTA'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('LA ÚLTIMA CARTA'), findsOneWidget);
  });

  test('the roster: 12 R, 10 SR, 7 SSR and 3 UL, with unique ids, and harder as they rise', () {
    final by = <Rarity, List<Usurpador>>{};
    for (final u in UsurpadorCatalog.all) {
      by.putIfAbsent(u.rarity, () => []).add(u);
    }
    expect(
      {for (final e in by.entries) e.key: e.value.length},
      {Rarity.r: 12, Rarity.sr: 10, Rarity.ssr: 7, Rarity.ul: 3},
    );
    expect(UsurpadorCatalog.all.map((u) => u.id).toSet(), hasLength(32));
    int seron(Usurpador u) => u.requirements
        .firstWhere((r) => r.kind == RequirementKind.seron)
        .target;
    int top(Rarity r) => by[r]!.map(seron).reduce((a, b) => a > b ? a : b);
    int low(Rarity r) => by[r]!.map(seron).reduce((a, b) => a < b ? a : b);
    expect(top(Rarity.r) < low(Rarity.sr), isTrue);
    expect(top(Rarity.sr) < low(Rarity.ssr), isTrue);
    expect(top(Rarity.ssr) < low(Rarity.ul), isTrue);
  });
}
