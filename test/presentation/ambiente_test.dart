import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_library_screen.dart';
import 'package:constelar/presentation/screens/sunny/sunny_views.dart';
import 'package:constelar/presentation/state/estrenos_providers.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart'
    show ambienteWave;
import 'package:constelar/presentation/widgets/ambiente/ambiente_switch.dart';
import 'package:constelar/presentation/widgets/settled_fade.dart';
import 'package:constelar/presentation/widgets/sky/starfield.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sky.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sun.dart';
import 'package:constelar/presentation/widgets/sky/tsuki_moon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  // The skies never stop moving: pump time instead of settling.
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  // The router lives as long as the app: each test starts in Inicio.
  setUp(() => appRouter.go('/inicio'));

  test('an unknown or missing ambiente is Tsuki; each has an other', () {
    expect(Ambiente.byName(null), Ambiente.tsuki);
    expect(Ambiente.byName('cine'), Ambiente.tsuki);
    expect(Ambiente.byName('sunny'), Ambiente.sunny);
    expect(Ambiente.tsuki.other, Ambiente.sunny);
    expect(Ambiente.sunny.other, Ambiente.tsuki);
  });

  testWidgets('the switch turns the app to Sunny, opens its sky, and stays', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);

    // Tsuki: the moon and its night.
    expect(find.byType(TsukiMoon), findsOneWidget);
    expect(find.byType(TsukiStarfield), findsOneWidget);
    expect(find.byType(SunnySky), findsNothing);

    await tester.tap(find.text('Sunny'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Mid-reveal the old screen lies over the new one as a picture, the
    // circle wiping it away: under it only the new sky is left.
    expect(ambienteWave.value, isNotNull);
    expect(find.byType(SunnySky), findsOneWidget);
    expect(find.byType(TsukiStarfield), findsNothing);

    await _settle(tester);
    expect(ambienteWave.value, isNull);
    // Once open, only Sunny's sky is left.
    expect(find.byType(SunnySky), findsOneWidget);
    expect(find.byType(TsukiStarfield), findsNothing);
    expect(find.byType(SunnyHero), findsOneWidget);
    expect(find.byType(SunnySun), findsOneWidget);
    expect(find.byType(TsukiMoon), findsNothing);
    expect(find.text('Tu cine está vacío'), findsOneWidget);
    expect(await store.prefs.watch('ambiente').first, 'sunny');

    // Biblioteca in Sunny: the cinema; then back to Tsuki from Inicio.
    await tester.tap(find.text('Biblioteca'));
    await _settle(tester);
    expect(find.byType(MovieLibraryScreen), findsOneWidget);
    await tester.tap(find.text('Inicio'));
    await _settle(tester);
    await tester.tap(find.text('Tsuki'));
    await _settle(tester);
    expect(find.byType(MovieLibraryScreen), findsNothing);
    expect(find.byType(TsukiStarfield), findsOneWidget);
    expect(await store.prefs.watch('ambiente').first, 'tsuki');
  });

  testWidgets('Constelar opens in the ambiente it was left in', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    expect(find.byType(SunnyHero), findsOneWidget);
    expect(find.byType(SunnySky), findsOneWidget);
    expect(find.byType(TsukiStarfield), findsNothing);
  });

  testWidgets('with reduced motion the change is instant', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    await tester.tap(find.text('Sunny'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(SunnySky), findsOneWidget);
    expect(find.byType(TsukiStarfield), findsNothing);
    await _settle(tester);
  });

  Future<MemoryStore> open(WidgetTester tester, {bool news = false}) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          if (news) otherAmbienteNewsProvider.overrideWithValue(true),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);
    return store;
  }

  Future<void> drag(WidgetTester tester, double fraction) async {
    final pill = find.byType(AmbienteSwitch);
    final from = tester.getCenter(pill) - const Offset(70, 0);
    final g = await tester.startGesture(from);
    final travel = tester.getSize(pill).width / 2;
    for (var i = 1; i <= 6; i++) {
      await g.moveTo(from + Offset(travel * fraction * i / 6, 0));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pump(const Duration(milliseconds: 400));
    // Held: the other sky opens over this one as far as the finger went.
    expect(find.byType(SunnySky), findsOneWidget);
    expect(find.byType(TsukiStarfield), findsOneWidget);
    await g.up();
  }

  testWidgets('dragged, the other sky opens with the finger; let go short '
      'of the middle it closes, past it the ambiente changes', (tester) async {
    final store = await open(tester);
    await drag(tester, 0.3);
    await _settle(tester);
    expect(find.byType(SunnySky), findsNothing);
    expect(find.byType(TsukiStarfield), findsOneWidget);
    expect(await store.prefs.watch('ambiente').first, isNot('sunny'));

    await drag(tester, 0.8);
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, 'sunny');
    expect(find.byType(SunnySky), findsOneWidget);
    expect(find.byType(TsukiStarfield), findsNothing);
    expect(find.byType(SunnyHero), findsOneWidget);
  });

  testWidgets('a second touch while the new sky opens waits for it', (
    tester,
  ) async {
    final store = await open(tester);
    await tester.tap(find.text('Sunny'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Tsuki'));
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, 'sunny');
    await tester.tap(find.text('Tsuki'));
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, 'tsuki');
    // The tabs behind catch up with the change about now, each on a frame
    // of its own: not on the test's last one.
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('under the wave the first card is there from the first frame, '
      'whole: drawn for the first time under the old picture, not halfway '
      'through', (tester) async {
    await open(tester);
    for (final to in ['Sunny', 'Tsuki', 'Sunny']) {
      await _settle(tester);
      await tester.tap(find.text(to));
      await tester.pump();
    }
    expect(ambienteWave.value, isNotNull);
    final fades = tester.widgetList<SettledFade>(
      find.ancestor(
        of: find.byType(SunnyHero),
        matching: find.byType(SettledFade),
      ),
    );
    expect(fades, isNotEmpty);
    for (final f in fades) {
      expect(f.opacity.value, 1);
    }
    await _settle(tester, 30);
  });

  testWidgets('to a screen reader the lit half is no way back, and the '
      'other says when something waits there', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, news: true);
    final lit = tester.getSemantics(
      find.bySemanticsLabel('Tsuki, videojuegos'),
    );
    expect(lit.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    final other = tester.getSemantics(
      find.bySemanticsLabel('Sunny, películas y series, hay novedades ahí'),
    );
    expect(other.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();
  });
}
