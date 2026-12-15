import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/sunny/ciclo.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/sunny/ciclo_picker.dart';
import 'package:constelar/presentation/state/ciclo_providers.dart';
import 'package:constelar/presentation/widgets/sky/celestial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// Sunny at [level]: the Ciclos open with Solen, Sunny's own energy.
MemoryStore storeAt(int level, {SeronSource source = SeronSource.solenVista}) =>
    MemoryStore(
      seron: MemorySeronRepository([
        if (level > 1)
          SeronEntry(
            key: 'x',
            source: source,
            amount: SeronStanding.levelStart(level),
            title: 'x',
            at: DateTime(2026, 11, 1),
          ),
      ]),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<T> settle<T>(ProviderContainer c, ProviderListenable<T> p) async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    return c.read(p);
  }

  test('the Ciclos open in order, by the Controller\'s level', () {
    expect(CicloSolar.latestAt(1), CicloSolar.fotosfera);
    expect(CicloSolar.latestAt(9), CicloSolar.fotosfera);
    expect(CicloSolar.latestAt(10), CicloSolar.cromosfera);
    expect(CicloSolar.latestAt(64), CicloSolar.cromosfera);
    expect(CicloSolar.latestAt(99), CicloSolar.corona);
    expect(CicloSolar.nextAfter(1), CicloSolar.cromosfera);
    expect(CicloSolar.nextAfter(10), CicloSolar.corona);
    expect(CicloSolar.nextAfter(65), isNull);
    expect(CicloSolar.byName('corona'), CicloSolar.corona);
    expect(CicloSolar.byName('nada'), isNull);
    // Each shows one of the three suns.
    expect(
      CicloSolar.values.map((c) => c.look).toSet(),
      SunnyLook.values.toSet(),
    );
  });

  test("Tsuki's Seron doesn't open Sunny's Ciclos", () async {
    final c = ProviderContainer(
      overrides: storeAt(40, source: SeronSource.estrella).overrides,
    );
    addTearDown(c.dispose);
    c.listen(cicloSolarProvider, (_, _) {});
    expect(await settle(c, cicloSolarProvider), CicloSolar.fotosfera);
  });

  test('a new Controller sees Ciclo I and has nothing to celebrate', () async {
    final c = ProviderContainer(overrides: storeAt(1).overrides);
    addTearDown(c.dispose);
    c.listen(cicloSolarProvider, (_, _) {});
    c.listen(cicloNuevoProvider, (_, _) {});
    expect(await settle(c, cicloSolarProvider), CicloSolar.fotosfera);
    expect(await settle(c, cicloNuevoProvider), isNull);
    await c.read(cicloActionsProvider).choose(CicloSolar.corona);
    expect(
      await settle(c, cicloSolarProvider),
      CicloSolar.fotosfera,
      reason: 'a locked Ciclo cannot be chosen',
    );
  });

  test('the deepest open Ciclo shows, is celebrated once, and any open one '
      'can be chosen', () async {
    final c = ProviderContainer(overrides: storeAt(65).overrides);
    addTearDown(c.dispose);
    c.listen(cicloSolarProvider, (_, _) {});
    c.listen(cicloNuevoProvider, (_, _) {});
    expect(await settle(c, cicloSolarProvider), CicloSolar.corona);
    expect(await settle(c, cicloNuevoProvider), CicloSolar.corona);

    await c.read(cicloActionsProvider).celebrated(CicloSolar.corona);
    expect(await settle(c, cicloNuevoProvider), isNull);

    await c.read(cicloActionsProvider).choose(CicloSolar.fotosfera);
    expect(await settle(c, cicloSolarProvider), CicloSolar.fotosfera);
  });

  testWidgets('the picker shows locked Ciclos with their level', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: storeAt(10).overrides,
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: CicloPicker()),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Nv. 65'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    expect(find.text('CICLO II'), findsOneWidget);

    await tester.tap(find.text('Nv. 65'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      find.byType(CicloPeek),
      findsOneWidget,
      reason: 'a peek, not a choice',
    );
    expect(find.text('Se abre en el nivel 65'), findsOneWidget);
  });
}
