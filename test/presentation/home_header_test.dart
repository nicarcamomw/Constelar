import 'package:constelar/main.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('the hour turns at 5, 12, 20 and midnight, and only then', () {
    expect(
      nextHourTurn(DateTime(2026, 12, 10, 4, 59)),
      DateTime(2026, 12, 10, 5),
    );
    expect(nextHourTurn(DateTime(2026, 12, 10, 5)), DateTime(2026, 12, 10, 12));
    expect(
      nextHourTurn(DateTime(2026, 12, 10, 19, 59)),
      DateTime(2026, 12, 10, 20),
    );
    expect(nextHourTurn(DateTime(2026, 12, 31, 23)), DateTime(2027, 1, 1));
    expect(
      hourTurnOf(DateTime(2026, 12, 10, 20)),
      hourTurnOf(DateTime(2026, 12, 10, 23, 59)),
    );
    expect(
      hourTurnOf(DateTime(2026, 12, 10, 19, 59)),
      isNot(hourTurnOf(DateTime(2026, 12, 10, 20))),
    );
    expect(
      hourTurnOf(DateTime(2026, 12, 10, 23, 59)),
      isNot(hourTurnOf(DateTime(2026, 12, 11, 0, 1))),
    );
  });

  testWidgets('Inicio left open greets the night when it comes', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 10, 19, 59, 58);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
        ],
        child: const ConstelarApp(),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    Finder greets(String g) => find.textContaining(g, findRichText: true);
    expect(greets('Buenas tardes'), findsOneWidget);
    expect(greets('Buenas tardes, Controlador'), findsOneWidget);

    // Two seconds later it's night: no tap, no rebuild asked for.
    now = DateTime(2026, 12, 10, 20, 0, 1);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(greets('Buenas noches'), findsOneWidget);
    expect(greets('Buenas tardes'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
