import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sky/sky_map.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/sun_map.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/widgets/sky/share_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

final _at = DateTime(2026);

Game _g(String id, String genre, {bool star = true}) => Game(
  id: id,
  title: id,
  status: star ? GameStatus.terminado : GameStatus.abandonado,
  genres: [genre],
  addedAt: _at,
  updatedAt: _at,
);

Future<void> _open(
  WidgetTester tester,
  Size size,
  void Function(BuildContext) open, {
  String locale = 'es',
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => open(context),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('Tsuki\'s sky: its stars, and the fullest constellations first', (
    tester,
  ) async {
    final map = SkyMap.of([
      for (var i = 0; i < 3; i++) _g('r$i', 'RPG'),
      for (var i = 0; i < 2; i++) _g('t$i', 'Terror'),
      _g('p', 'Puzzle'),
      _g('a', 'Acción'),
      _g('v', 'Aventura'),
      // Left behind: no star, and its genre no constellation.
      _g('d', 'Deportes', star: false),
    ]);
    await _open(tester, const Size(412, 900), (c) => showShareSky(c, map));
    expect(find.text('8 estrellas'), findsOneWidget);
    expect(find.text('5 constelaciones'), findsOneWidget);
    expect(find.text('RPG · 3'), findsOneWidget);
    expect(find.text('Terror · 2'), findsOneWidget);
    // Four of them, no more.
    expect(find.textContaining(' · '), findsNWidgets(4));
    final card = tester.getSize(find.byType(ShareSkyCard));
    expect(card.height / card.width, closeTo(16 / 9, 0.01));
    expect(find.text('Compartir').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sunny\'s, on a small phone and in the other languages', (
    tester,
  ) async {
    final map = SunMap.of([
      for (final (i, g) in ['drama', 'cienciaFiccion', 'documental'].indexed)
        Movie(
          id: 'm$i',
          title: 'm$i',
          status: MovieStatus.vista,
          genres: [g],
          addedAt: _at,
          updatedAt: _at,
        ),
    ]);
    for (final locale in ['es', 'en', 'ja']) {
      await _open(
        tester,
        const Size(320, 560),
        (c) => showShareSunSky(c, map),
        locale: locale,
      );
      expect(find.byType(ShareSkyCard), findsOneWidget);
      expect(find.textContaining(' · 1'), findsNWidgets(3));
      expect(tester.takeException(), isNull, reason: locale);
      Navigator.of(tester.element(find.byType(ShareSkyCard))).pop();
      await tester.pump(const Duration(seconds: 1));
    }
  });
}
