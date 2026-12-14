import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/profile/profile_screen.dart';
import 'package:constelar/presentation/state/estrenos_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/widgets/ambiente/ambiente_peek_card.dart';
import 'package:constelar/presentation/widgets/ambiente/ambiente_switch.dart';
import 'package:constelar/presentation/widgets/sky/starfield.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sky.dart';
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

  Future<MemoryStore> open(
    WidgetTester tester, {
    int news = 0,
    Future<void> Function(MemoryStore)? seed,
  }) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await seed?.call(store);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          // A night: there's time left for a film.
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 14, 21)),
          otherAmbienteNewsCountProvider.overrideWithValue(news),
          otherAmbienteNewsProvider.overrideWithValue(news > 0),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);
    return store;
  }

  Finder inCard(String text) => find.descendant(
    of: find.byType(AmbientePeekCard),
    matching: find.text(text),
  );

  testWidgets('held still, the switch shows what waits in Sunny without '
      'going there; let go, it hides', (tester) async {
    final store = await open(
      tester,
      news: 2,
      seed: (store) => store.movies.save(
        Movie.fromResult(
          DemoMovieSearch.movies.first,
          status: MovieStatus.porVer,
          now: DateTime(2026),
        ),
      ),
    );
    final g = await tester.startGesture(
      tester.getCenter(find.byType(AmbienteSwitch)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AmbientePeekCard), findsOneWidget);
    expect(inCard('Sunny'), findsOneWidget);
    expect(inCard('Dune'), findsOneWidget);
    expect(inCard('2 estrenos nuevos'), findsOneWidget);
    expect(inCard('0 vistas · 1 por ver'), findsOneWidget);
    expect(inCard('Desliza hacia allá para ir'), findsOneWidget);
    // A glimpse of the other sky at the finger, the app still in Tsuki.
    expect(find.byType(SunnySky), findsOneWidget);

    await g.up();
    await _settle(tester);
    expect(find.byType(AmbientePeekCard), findsNothing);
    expect(find.byType(SunnySky), findsNothing);
    expect(find.byType(TsukiStarfield), findsOneWidget);
    expect(await store.prefs.watch('ambiente').first, isNot('sunny'));
  });

  testWidgets('held, then slid past the middle, it changes', (tester) async {
    final store = await open(tester);
    final pill = find.byType(AmbienteSwitch);
    final from = tester.getCenter(pill) - const Offset(70, 0);
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(AmbientePeekCard), findsOneWidget);
    final travel = tester.getSize(pill).width / 2;
    for (var i = 1; i <= 6; i++) {
      await g.moveTo(from + Offset(travel * 0.8 * i / 6, 0));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await g.up();
    await _settle(tester);
    expect(find.byType(AmbientePeekCard), findsNothing);
    expect(await store.prefs.watch('ambiente').first, 'sunny');
  });

  testWidgets('animations off in Perfil stills the app', (tester) async {
    final store = await open(tester);
    appRouter.go('/perfil');
    await _settle(tester);
    final row = find.text('Animaciones');
    await tester.scrollUntilVisible(
      row,
      300,
      scrollable: find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await _settle(tester, 4);
    await tester.tap(row);
    await _settle(tester, 4);
    expect(await store.prefs.watch('animations').first, 'off');
    final context = tester.element(find.byType(ProfileScreen));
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
    appRouter.go('/perfil');
    await _settle(tester);
    final list = find.descendant(
      of: find.byType(ProfileScreen),
      matching: find.byType(Scrollable),
    ).first;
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
    expect(find.byIcon(Icons.wb_sunny_rounded), findsWidgets);

    // A tap on the switch, then a hold while that sky still opens: it stays.
    appRouter.go('/inicio');
    await _settle(tester);
    await tester.tap(find.text('Tsuki'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final g = await tester.startGesture(tester.getCenter(home));
    await tester.pump(const Duration(milliseconds: 600));
    await g.up();
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, 'tsuki');
  });
}
