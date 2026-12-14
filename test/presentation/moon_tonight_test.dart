import 'package:constelar/domain/logic/body_tone.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/sky/moon_phase.dart';
import 'package:constelar/presentation/widgets/sky/tsuki_moon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  Future<TsukiMoon> moonOn(WidgetTester tester, DateTime at) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => at),
        ],
        child: const ConstelarApp(),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return tester.widget<TsukiMoon>(find.byType(TsukiMoon));
  }

  testWidgets('Inicio shows the real Moon of the night: full on a full '
      'moon, a crescent days after a new one', (tester) async {
    var moon = await moonOn(tester, DateTime.utc(2024, 1, 25, 17, 54));
    expect(moon.phase, closeTo(0.5, 0.003));
    expect(moonLit(moon.phase!), greaterThan(0.99));

    // Her tone is the hour's.
    expect(moon.tone, BodyTone.moonAt(DateTime.utc(2024, 1, 25, 17, 54)));

    moon = await moonOn(tester, DateTime.utc(2024, 1, 14, 12));
    expect(moon.phase, inInclusiveRange(0.08, 0.12));
    expect(moonLit(moon.phase!), lessThan(0.15));
  });

  test('the Sun lights her from the right while she grows in the north, '
      'from the left in the south, and from behind us when full', () {
    final north = moonSunlight(0.2);
    final south = moonSunlight(0.2, south: true);
    expect(north.x, greaterThan(0));
    expect(south.x, lessThan(0));
    expect(moonSunlight(0.5).z, closeTo(1, 1e-9));
    expect(moonSunlight(0).z, closeTo(-1, 1e-9));
    // Waning: the other side.
    expect(moonSunlight(0.8).x, lessThan(0));
  });
}
