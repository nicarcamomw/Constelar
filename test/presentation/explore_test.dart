import 'package:constelar/domain/catalog/platform_family.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/explore/sunny_explore_screen.dart';
import 'package:constelar/presentation/screens/explore/tsuki_explore_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart'
    show clockProvider;
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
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

Future<ProviderContainer> _open(WidgetTester tester, String ambiente) async {
  tester.view.physicalSize = const Size(412, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = MemoryStore();
  await store.prefs.set('language', 'es');
  await store.prefs.set('ambiente', ambiente);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...store.overrides,
        // A day with nothing to celebrate: no row before the first.
        clockProvider.overrideWithValue(() => DateTime(2026, 5, 20, 21)),
      ],
      child: const ConstelarApp(),
    ),
  );
  await _settle(tester, 30);
  return ProviderScope.containerOf(tester.element(find.byType(ConstelarApp)));
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));

  testWidgets('Explorar takes the place of Perfil; a row\'s "Ver todo" opens '
      'Buscar with its kind on', (tester) async {
    final c = await _open(tester, 'sunny');
    await tester.tap(find.text('Explorar'));
    await _settle(tester, 20);
    expect(find.byType(SunnyExploreScreen), findsOneWidget);
    expect(find.text('Películas del momento'), findsOneWidget);

    await tester.tap(find.text('Ver todo').hitTestable().first);
    await _settle(tester);
    expect(appRouter.routerDelegate.currentConfiguration.uri.path, '/buscar');
    expect(c.read(movieSearchKindProvider), SearchKind.movies);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Tsuki\'s Explorar: "Ver todo" of this year\'s clears the '
      'filters in Buscar', (tester) async {
    final c = await _open(tester, 'tsuki');
    c.read(gameFiltersProvider.notifier).toggleFamily(PlatformFamily.pc);
    expect(c.read(gameFiltersProvider).isEmpty, isFalse);
    await tester.tap(find.text('Explorar'));
    await _settle(tester, 20);
    expect(find.byType(TsukiExploreScreen), findsOneWidget);

    await tester.tap(find.text('Ver todo').hitTestable().first);
    await _settle(tester);
    expect(appRouter.routerDelegate.currentConfiguration.uri.path, '/buscar');
    expect(c.read(gameFiltersProvider).isEmpty, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
