import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_detail_screen.dart';
import 'package:constelar/presentation/widgets/baked_backdrop.dart';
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

  testWidgets('a tap on the poster shows the eye; the eye shows the still '
      'behind it, and brings the poster back', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'sunny');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    await _settle(tester);
    appRouter.push(
      '/pelicula/${Uri.encodeComponent('tmdb:990001')}',
      extra: const MovieResult(
        id: 990001,
        title: 'Una de prueba',
        poster: '/poster.jpg',
        backdrop: '/fondo.jpg',
      ),
    );
    await _settle(tester);
    expect(find.byType(MovieDetailScreen), findsOneWidget);
    expect(find.text('Una de prueba'), findsOneWidget);

    final eye = find.bySemanticsLabel('Ver el fondo');
    final back = find.bySemanticsLabel('Volver al póster');
    double poster() => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.byType(Hero),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;
    double lit() => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.byType(BakedBackdrop).last,
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;

    // The eye hides (from screen readers too) until the poster is touched.
    expect(eye, findsNothing);
    await tester.tap(find.byType(Hero));
    await _settle(tester, 4);
    expect(eye, findsOneWidget);
    await tester.tap(eye);
    await _settle(tester, 6);
    expect(back, findsOneWidget);
    expect(poster(), 0, reason: 'the poster is away');
    // What shows is the ficha's own backdrop behind, come up bright; no
    // second copy of it in the poster's place.
    expect(find.byType(BakedBackdrop), findsNWidgets(2));
    expect(lit(), 1);

    // The eye stays as the way back while the poster is away.
    await _settle(tester, 60);
    await tester.tap(back);
    await _settle(tester, 6);
    expect(eye, findsOneWidget);
    expect(poster(), 1);
    expect(lit(), 0);
  });
}
