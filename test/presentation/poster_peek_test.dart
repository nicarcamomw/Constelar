import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_detail_screen.dart';
import 'package:constelar/presentation/widgets/net_image.dart';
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

  testWidgets('two taps on the poster turn it into the still, and back', (
    tester,
  ) async {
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

    CrossFadeState state() => tester
        .widget<AnimatedCrossFade>(
          find.ancestor(
            of: find.byType(Hero),
            matching: find.byType(AnimatedCrossFade),
          ),
        )
        .crossFadeState;
    String? still() => tester
        .widgetList<NetImage>(find.byType(NetImage))
        .map((i) => i.url)
        .where((u) => u.contains('/fondo.jpg'))
        .firstOrNull;

    // Nothing floats over the poster, and the still isn't fetched yet.
    expect(find.bySemanticsLabel('Ver una escena'), findsOneWidget);
    expect(still(), isNull);
    expect(state(), CrossFadeState.showFirst);

    await tester.tap(find.byType(Hero));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.byType(Hero));
    await _settle(tester, 6);
    expect(state(), CrossFadeState.showSecond);
    // The still in the poster's place, as sharp as the screen.
    expect(still(), contains('/w1280/'));
    expect(find.bySemanticsLabel('Volver a la portada'), findsOneWidget);

    final where = tester.getCenter(find.byType(AnimatedCrossFade).first);
    await tester.tapAt(where);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(where);
    await _settle(tester, 6);
    expect(state(), CrossFadeState.showFirst);
  });
}
