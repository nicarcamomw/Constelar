import 'package:constelar/core/theme/constelar_icons.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/profile/profile_screen.dart';
import 'package:constelar/presentation/screens/profile/settings_screen.dart';
import 'package:constelar/presentation/state/estrenos_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/ambiente/ambiente_switch.dart';
import 'package:constelar/presentation/widgets/sky/starfield.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sky.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sun.dart';
import 'package:constelar/presentation/widgets/sky/tsuki_moon.dart';
import 'package:constelar/presentation/widgets/sky/sky_mood.dart';
import 'package:constelar/presentation/widgets/still_raster.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  Future<MemoryStore> open(WidgetTester tester, {bool news = false}) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          // A night: there's time left for a film.
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 14, 21)),
          otherAmbienteNewsProvider.overrideWithValue(news),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);
    return store;
  }

  testWidgets('held a while, then slid past the middle, it still changes', (
    tester,
  ) async {
    final store = await open(tester);
    final pill = find.byType(AmbienteSwitch);
    final from = tester.getCenter(pill) - const Offset(70, 0);
    // Held and let go without moving: nothing.
    final still = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 700));
    await still.up();
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, isNot('sunny'));

    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 600));
    final travel = tester.getSize(pill).width / 2;
    for (var i = 1; i <= 6; i++) {
      await g.moveTo(from + Offset(travel * 0.8 * i / 6, 0));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await g.up();
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, 'sunny');
  });

  testWidgets('the switch\'s glyphs light up without being drawn again on '
      'every frame', (tester) async {
    final store = await open(tester);
    final glyphs = find.descendant(
      of: find.byType(AmbienteSwitch),
      matching: find.byType(StillRaster, skipOffstage: false),
      skipOffstage: false,
    );
    expect(glyphs, findsNWidgets(4), reason: 'each half, unlit and lit');
    await tester.tap(find.text('Sunny'));
    final before = StillRaster.taken;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // The two that weren't seen yet, and the odd word elsewhere on Inicio:
    // not two on each of twenty frames.
    expect(StillRaster.taken - before, lessThan(10));
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, 'sunny');
  });

  testWidgets('a touch on the world it is in changes nothing, its rim '
      'included; on the other half it changes', (tester) async {
    final store = await open(tester);
    final pill = tester.getRect(find.byType(AmbienteSwitch));
    for (final at in [
      tester.getCenter(find.text('Tsuki')),
      Offset(pill.left + 60, pill.top + 2),
    ]) {
      await tester.tapAt(at);
      await _settle(tester);
      expect(await store.prefs.watch('ambiente').first, isNot('sunny'));
      expect(find.byType(SunnySky), findsNothing);
    }
    await tester.tapAt(Offset(pill.right - 60, pill.top + 2));
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, 'sunny');
    await tester.tap(find.text('Sunny'));
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, 'sunny');
  });

  testWidgets('the sky can be calmed or held still in Ajustes', (tester) async {
    addTearDown(() => SkyMoods.choose(SkyMood.full));
    final store = await open(tester);
    appRouter.go('/inicio/perfil/ajustes');
    await _settle(tester);
    final still = find.text('Quieto');
    await tester.scrollUntilVisible(
      still,
      300,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    // Its row clear of the title above.
    await tester.drag(find.byType(SettingsScreen), const Offset(0, 250));
    await _settle(tester);
    await tester.tap(still);
    await _settle(tester, 4);
    expect(await store.prefs.watch('sky_mood').first, 'still');
    expect(SkyMoods.now.value, SkyMood.still);
    // Only the sky: the app itself still moves.
    final context = tester.element(find.byType(SettingsScreen));
    expect(MediaQuery.disableAnimationsOf(context), isFalse);
    await tester.tap(find.text('Completo'));
    await _settle(tester, 4);
    expect(SkyMoods.now.value, SkyMood.full);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('animations off in Ajustes stills the app', (tester) async {
    final store = await open(tester);
    appRouter.go('/inicio/perfil/ajustes');
    await _settle(tester);
    final row = find.text('Animaciones');
    await tester.scrollUntilVisible(
      row,
      300,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await _settle(tester, 4);
    await tester.tap(row);
    await _settle(tester, 4);
    expect(await store.prefs.watch('animations').first, 'off');
    final context = tester.element(find.byType(SettingsScreen));
    expect(MediaQuery.disableAnimationsOf(context), isTrue);

    // A change of ambiente is then instant.
    appRouter.go('/inicio');
    await _settle(tester);
    await tester.tap(find.text('Sunny'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(SunnySky), findsOneWidget);
    expect(find.byType(TsukiStarfield), findsNothing);
    await _settle(tester);
  });

  testWidgets('Perfil keeps where each ambiente was left', (tester) async {
    final store = await open(tester);
    appRouter.go('/inicio/perfil');
    await _settle(tester);
    final list = find
        .descendant(
          of: find.byType(ProfileScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    ScrollPosition pos() => tester.state<ScrollableState>(list).position;
    pos().jumpTo(400);
    await _settle(tester, 2);

    await store.prefs.set('ambiente', 'sunny');
    await _settle(tester);
    expect(pos().pixels, 0);
    pos().jumpTo(150);
    await _settle(tester, 2);

    await store.prefs.set('ambiente', 'tsuki');
    await _settle(tester);
    expect(pos().pixels, 400);
    await store.prefs.set('ambiente', 'sunny');
    await _settle(tester);
    expect(pos().pixels, 150);
  });

  testWidgets('holding Inicio in the bar changes the ambiente, from any tab, '
      'and waits for a sky still opening', (tester) async {
    final store = await open(tester);
    final home = find.text('Inicio');
    appRouter.go('/biblioteca');
    await _settle(tester);
    await tester.longPress(home);
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, 'sunny');
    // The bar wears Sunny's sun at home.
    expect(find.byIcon(ConstelarIcons.sun), findsWidgets);

    // A tap on the switch, then a hold while that sky still opens: it stays.
    appRouter.go('/inicio');
    await _settle(tester);
    await tester.tap(find.text('Tsuki'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // Mid-fade both bars are there; only the arriving one takes a finger.
    final g = await tester.startGesture(tester.getCenter(home.hitTestable()));
    await tester.pump(const Duration(milliseconds: 600));
    await g.up();
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, 'tsuki');
  });

  testWidgets('the moon and the sun turn on one wheel as the ambiente '
      'changes: both mid-turn, one at rest', (tester) async {
    await open(tester);
    expect(find.byType(TsukiMoon), findsOneWidget);
    expect(find.byType(SunnySun), findsNothing);
    await tester.tap(find.text('Sunny'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(TsukiMoon), findsOneWidget);
    expect(find.byType(SunnySun), findsOneWidget);
    await _settle(tester);
    expect(find.byType(TsukiMoon), findsNothing);
    expect(find.byType(SunnySun), findsOneWidget);
  });

  testWidgets('with animations off the wheel does not turn', (tester) async {
    final store = MemoryStore();
    await store.prefs.set('animations', 'off');
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    await tester.tap(find.text('Sunny'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(TsukiMoon), findsNothing);
    expect(find.byType(SunnySun), findsOneWidget);
    await _settle(tester);
  });
}
