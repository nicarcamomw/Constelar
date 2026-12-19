import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_detail_screen.dart';
import 'package:constelar/presentation/widgets/peek_art.dart';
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

  testWidgets('two taps on the poster hide it for the still behind the '
      'page, lit, and two more bring it back', (tester) async {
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

    double posterShown() => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.byType(Hero),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;
    // The still in its full light, over the darkened one.
    Finder lit() => find.descendant(
      of: find.byType(PeekLit),
      matching: find.byType(AnimatedOpacity),
    );
    final page = tester.getTopLeft(find.text('Una de prueba'));

    expect(find.bySemanticsLabel('Ver una escena'), findsOneWidget);
    expect(posterShown(), 1);
    expect(lit(), findsNothing);

    final where = tester.getCenter(find.byType(Hero));
    await tester.tapAt(where);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(where);
    await _settle(tester, 8);
    expect(posterShown(), 0);
    expect(tester.widget<AnimatedOpacity>(lit()).opacity, 1);
    expect(find.bySemanticsLabel('Volver a la portada'), findsOneWidget);
    // The page didn't move.
    expect(tester.getTopLeft(find.text('Una de prueba')), page);

    await tester.tapAt(where);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(where);
    await _settle(tester, 8);
    expect(posterShown(), 1);
    expect(tester.widget<AnimatedOpacity>(lit()).opacity, 0);
  });
}
