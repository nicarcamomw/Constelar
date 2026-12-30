import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/repositories/seron_repository.dart';
import 'package:constelar/domain/usurpadores/usurpador_catalog.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/screens/home/home_screen.dart';
import 'package:constelar/presentation/screens/profile/profile_screen.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart';
import 'package:constelar/presentation/widgets/drawn_in.dart';
import 'package:constelar/presentation/widgets/glass/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

Future<void> _settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The screen's own size, as MediaQuery reports it (the surface alone
/// doesn't change what the layout sees).
void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  testWidgets('the nav bar: tap again for the top, back goes home, hold '
      'Inicio to switch ambiente', (tester) async {
    _size(tester, const Size(412, 900));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);

    // Perfil, from the avatar up on Inicio, scrolled down.
    appRouter.go('/inicio/perfil');
    await _settle(tester);
    final list = find.descendant(
      of: find.byType(ProfileScreen),
      matching: find.byType(Scrollable),
    );
    final scrollable = tester.state<ScrollableState>(list.first);
    // Far enough from its foot, where the bar opens again.
    scrollable.position.jumpTo(300);
    await tester.pump();
    // The bar stepped aside going down; a little up brings it back.
    await tester.drag(list.first, const Offset(0, 60));
    await _settle(tester, 4);
    expect(scrollable.position.pixels, greaterThan(100));

    // Scrolling down draws the bar in (its labels fold away, its tabs stay
    // in reach); scrolling up opens it again.
    double labelHeight() => tester
        .getSize(
          find
              .ancestor(
                of: find.text('Biblioteca'),
                matching: find.byType(DrawnIn),
              )
              .first,
        )
        .height;
    final open = labelHeight();
    expect(open, greaterThan(8));
    final wide = tester.getSize(find.byType(GlassPanel).first).width;
    await tester.drag(list.first, const Offset(0, -500));
    await _settle(tester, 6);
    expect(scrollable.position.extentAfter, greaterThan(0));
    expect(labelHeight(), 0);
    expect(
      tester.getSize(find.byType(GlassPanel).first).width,
      lessThan(wide - 40),
    );
    expect(find.text('Biblioteca').hitTestable(), findsNothing);
    await tester.drag(list.first, const Offset(0, 200));
    await _settle(tester, 6);
    expect(labelHeight(), open);

    // Inicio tapped again over Perfil: back to Inicio itself.
    await tester.tap(find.text('Inicio'));
    await _settle(tester, 8);
    expect(appRouter.routerDelegate.currentConfiguration.uri.path, '/inicio');
    expect(find.byType(ProfileScreen), findsNothing);

    // Buscar tapped again on its own page opens the keyboard on its field.
    final searchTab = find.descendant(
      of: find.byType(AnimatedSlide),
      matching: find.text('Buscar'),
    );
    await tester.tap(searchTab);
    await _settle(tester);
    bool fieldFocused() => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byType(SearchScreen),
            matching: find.byType(EditableText),
          ),
        )
        .focusNode
        .hasFocus;
    expect(fieldFocused(), isFalse);
    await tester.tap(searchTab);
    await _settle(tester, 4);
    expect(fieldFocused(), isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    FocusManager.instance.primaryFocus?.unfocus();
    await _settle(tester, 4);

    // Android's back from another tab goes home instead of leaving.
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(appRouter.routerDelegate.currentConfiguration.uri.path, '/inicio');
    expect(find.byType(HomeScreen), findsOneWidget);

    // Holding Inicio switches to Sunny.
    await tester.longPress(find.text('Inicio'));
    await _settle(tester);
    expect(await store.prefs.watch('ambiente').first, 'sunny');
  });

  testWidgets('a dot on the avatar when something new arrives, gone once '
      'Perfil is seen', (tester) async {
    _size(tester, const Size(412, 900));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    final dot = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.hint == 'Hay algo nuevo',
    );
    expect(dot, findsNothing, reason: 'the first look is the baseline');

    // A Usurpador earned (its reveal already shown).
    final at = DateTime(2026, 12, 7);
    await store.trophies.restore(
      EarnedTrophy(id: UsurpadorCatalog.all.first.id, earnedAt: at, seenAt: at),
    );
    await _settle(tester);
    expect(dot, findsOneWidget);

    appRouter.go('/inicio/perfil');
    await _settle(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);
    await tester.tap(find.text('Inicio'));
    await _settle(tester);
    expect(dot, findsNothing);
  });

  testWidgets('a dot on Biblioteca when an awaited game comes out', (
    tester,
  ) async {
    _size(tester, const Size(412, 900));
    final now = DateTime(2026, 12, 7, 20);
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.games.save(
      Game(
        id: 'g1',
        title: 'Estrella Lejana',
        status: GameStatus.pendiente,
        igdbId: 987654,
        addedAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 10, 1),
      ),
    );
    // Asked already today: IGDB said it came out two days ago.
    await store.prefs.set(
      'estrenos',
      ReleaseCache(
        checkedAt: now,
        items: {'g:g1': ReleaseInfo(date: DateTime(2026, 12, 5))},
      ).encode(),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
        ],
        child: const ConstelarApp(),
      ),
    );
    await _settle(tester);
    final dot = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.hint == 'Salió algo que esperabas',
    );
    expect(dot, findsOneWidget);

    // Biblioteca shows it at the top, and the dot goes.
    await tester.tap(find.text('Biblioteca').last);
    await _settle(tester);
    expect(find.text('Recién salido'.toUpperCase()), findsOneWidget);
    expect(find.textContaining('Ya salió'), findsOneWidget);
    await tester.tap(find.text('Inicio'));
    await _settle(tester);
    expect(dot, findsNothing);
  });

  testWidgets('on a wide screen the tabs stand in a rail at the left', (
    tester,
  ) async {
    _size(tester, const Size(1100, 800));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);

    final inicio = tester.getCenter(find.text('Inicio'));
    final explorar = tester.getCenter(find.text('Explorar'));
    // One above the other, down the left edge.
    expect(inicio.dx, lessThan(120));
    expect(explorar.dx, closeTo(inicio.dx, 1));
    expect(explorar.dy, greaterThan(inicio.dy + 100));
    // The tabs start past the rail.
    expect(tester.getTopLeft(find.byType(HomeScreen)).dx, greaterThan(100));

    await tester.tap(find.text('Biblioteca').last);
    await _settle(tester);
    expect(
      appRouter.routerDelegate.currentConfiguration.uri.path,
      '/biblioteca',
    );
  });
}
