import 'dart:math' as math;

import 'package:constelar/domain/sunny/la_mancha.dart';
import 'package:constelar/domain/usurpadores/casa.dart';
import 'package:constelar/domain/usurpadores/usurpador.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/sunny/la_mancha_sheet.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:constelar/presentation/widgets/sky/celestial.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('La Mancha sits on the face, and its dweller is a UL', () {
    expect(LaMancha.x * LaMancha.x + LaMancha.y * LaMancha.y, lessThan(0.5));
    expect(LaMancha.contains(LaMancha.x, LaMancha.y), isTrue);
    expect(LaMancha.contains(-LaMancha.x, -LaMancha.y), isFalse);
    expect(LaMancha.dweller.rarity, Rarity.ul);
  });

  test('La Mancha turns with the Sun', () {
    // At rest, where it was put.
    final (x0, y0, z0) = LaMancha.at(0);
    expect(x0, closeTo(LaMancha.x, 1e-9));
    expect(y0, closeTo(LaMancha.y, 1e-9));
    expect(z0, greaterThan(0));
    // A globe carries it left as it turns, and round behind.
    final (x1, _, _) = LaMancha.at(0.3);
    expect(x1, lessThan(x0));
    final (_, _, behind) = LaMancha.at(math.pi);
    expect(behind, lessThan(0));
    expect(
      LaMancha.contains(LaMancha.x, LaMancha.y, angle: math.pi),
      isFalse,
      reason: 'nothing to touch while it is behind',
    );
    // Where it shows is where it answers.
    final (px, py, _) = LaMancha.at(1);
    expect(LaMancha.contains(px, py, angle: 1), isTrue);
    expect(LaMancha.contains(LaMancha.x, LaMancha.y, angle: 1), isFalse);
    // Whoever lives there is one of Sunny's, to be earned as the rest.
    expect(UsurpadorCatalog.all, contains(LaMancha.dweller));
    expect(LaMancha.dweller.casa, Casa.sunny);
  });

  testWidgets('a tap on La Mancha opens its dweller; elsewhere, a flare', (
    tester,
  ) async {
    await tester.runAsync(CelestialShaders.load);
    const size = 150.0;
    var opened = 0, visited = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [earnedByIdProvider.overrideWithValue(const {})],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => SunnySun(
                  size: size,
                  interactive: true,
                  onMancha: () {
                    opened++;
                    showGlassSheet<void>(
                      context,
                      builder: (_) => LaManchaSheet(onVisit: () => visited++),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final center = tester.getCenter(find.byType(SunnySun));
    const r = size / 2;

    await tester.tapAt(center + const Offset(-LaMancha.x * r, -LaMancha.y * r));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opened, 0, reason: 'the other side of the Sun just flares');

    await tester.tapAt(center + const Offset(LaMancha.x * r, LaMancha.y * r));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(opened, 1);
    expect(find.text('Afelio'), findsOneWidget);
    expect(find.text('el Eclipse que no termina'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // The way to him, with the sheet closed; and the flare settles.
    await tester.ensureVisible(find.text('Qué pide para despertar'));
    await tester.tap(find.text('Qué pide para despertar'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(visited, 1);
    expect(find.text('Afelio'), findsNothing);
  });
}
