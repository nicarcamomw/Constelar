import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/entities/media.dart';
import 'package:constelar/domain/sunny/movie_result.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:constelar/presentation/screens/game/game_detail_screen.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/search_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

class _Details implements GameSearchService {
  _Details(this.lang);
  final String? lang;

  @override
  Future<GameResult?> game(int igdbId) async => GameResult(
    id: igdbId,
    name: 'Hollow Knight',
    summary: lang == 'en'
        ? 'A 2D action adventure.'
        : 'Una aventura de acción en 2D.',
    summaryLang: lang,
    storyline: lang == 'en'
        ? 'A kingdom sleeps below.'
        : 'Bajo el pueblo duerme un reino.',
    storylineLang: lang,
    developers: const ['Team Cherry'],
    publishers: const ['Team Cherry', 'Fangamer'],
    screenshots: const ['sc1', 'sc2'],
    videos: const [
      MediaVideo(youtubeId: 'UAO2urG23S4', name: 'Launch Trailer'),
    ],
  );

  @override
  Future<List<GameResult>> search(String query) async => const [];
  @override
  Future<List<GameResult>> trending() async => const [];
  @override
  Future<List<GameResult>> similar(int igdbId) async => const [];
  @override
  Future<void> prefetchSimilar(Iterable<int> ids) async {}
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('details bring screenshots, trailers and the summary\'s language', () {
    final g = GameResult.fromJson({
      'id': 1,
      'name': 'X',
      'summary': 'Hola',
      'summaryLang': 'es',
      'storyline': 'Érase una vez',
      'developers': ['Team Cherry'],
      'publishers': ['Fangamer'],
      'screenshots': ['a', 'b'],
      'videos': [
        {'youtubeId': 'UAO2urG23S4', 'name': 'Trailer'},
        {'name': 'no id'},
      ],
    });
    expect(g.screenshots, ['a', 'b']);
    expect(
      g.videos.single.watchUrl.toString(),
      'https://www.youtube.com/watch?v=UAO2urG23S4',
    );
    expect(g.summaryLang, 'es');
    expect(g.storyline, 'Érase una vez');
    expect(g.developers, ['Team Cherry']);
    expect(g.publishers, ['Fangamer']);
    expect(GameResult.screenshotUrl('a'), contains('/t_screenshot_big/a.jpg'));

    final m = MovieResult.fromJson({
      'id': 2,
      'title': 'Dune',
      'videos': [
        {'youtubeId': 'Way9Dexny3w', 'name': 'Tráiler'},
      ],
      'images': ['/a.jpg'],
    });
    expect(m.videos.single.thumbnailUrl, contains('Way9Dexny3w'));
    expect(m.images, ['/a.jpg']);
  });

  Future<void> open(WidgetTester tester, String? lang) async {
    await tester.binding.setSurfaceSize(const Size(412, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final at = DateTime(2026, 11, 20);
    final store = MemoryStore(
      games: MemoryGameRepository([
        Game(
          id: 'h',
          title: 'Hollow Knight',
          status: GameStatus.jugando,
          igdbId: 14593,
          genres: const ['Metroidvania'],
          addedAt: at,
          updatedAt: at,
        ),
      ]),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...store.overrides,
          gameSearchServiceProvider.overrideWithValue(_Details(lang)),
          clockProvider.overrideWithValue(() => at),
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const GameDetailScreen(id: 'h'),
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets(
    'under the genres: trailers and pictures, then the summary, translated',
    (tester) async {
      await open(tester, 'es');
      expect(find.text('TRÁILERS E IMÁGENES'), findsOneWidget);
      expect(find.text('Launch Trailer'), findsOneWidget);
      expect(find.bySemanticsLabel('Imagen 1 de 2'), findsOneWidget);
      expect(find.text('RESUMEN'), findsOneWidget);
      expect(find.text('Una aventura de acción en 2D.'), findsOneWidget);
      // The summary, then who made it, then the story; both texts translated.
      expect(
        find.text('Traducido automáticamente del inglés'),
        findsNWidgets(2),
      );
      // Made and brought out by it; then Fangamer.
      expect(find.text('Team Cherry'), findsNWidgets(2));
      expect(find.text('Fangamer'), findsOneWidget);
      expect(find.text('DESARROLLADORA'), findsOneWidget);
      expect(find.text('DISTRIBUIDORAS'), findsOneWidget);
      expect(find.text('HISTORIA'), findsOneWidget);
      expect(find.text('Bajo el pueblo duerme un reino.'), findsOneWidget);
      // In that order, below the genres.
      double y(Finder f) => tester.getTopLeft(f).dy;
      expect(
        y(find.text('Metroidvania')),
        lessThan(y(find.text('TRÁILERS E IMÁGENES'))),
      );
      expect(
        y(find.text('TRÁILERS E IMÁGENES')),
        lessThan(y(find.text('RESUMEN'))),
      );

      // A picture opens full screen; it closes again.
      final first = find.bySemanticsLabel('Imagen 1 de 2');
      await tester.ensureVisible(first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(first);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('1 / 2'), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('1 / 2'), findsNothing);

      // Again: tapped twice it looks closer, and the finger moves the
      // picture then, not to the next one.
      Future<void> wait([int n = 6]) async {
        for (var i = 0; i < n; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.tap(first);
      await wait();
      final picture = find.byType(InteractiveViewer);
      double scale() => tester
          .widget<InteractiveViewer>(picture)
          .transformationController!
          .value
          .getMaxScaleOnAxis();
      final at = tester.getCenter(picture);
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(at);
      await wait();
      expect(scale(), greaterThan(2));
      await tester.dragFrom(at, const Offset(-300, 0));
      await wait();
      expect(find.text('1 / 2'), findsOneWidget, reason: 'it moved, closer');
      // Twice again: whole, and the next one is a swipe away.
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(at);
      await wait();
      expect(scale(), closeTo(1, 0.01));
      await tester.fling(picture, const Offset(-300, 0), 1000);
      await wait();
      expect(find.text('2 / 2'), findsOneWidget);

      // Pulled down a little it comes back; pulled further, it goes.
      await tester.dragFrom(at, const Offset(0, 60));
      await wait();
      expect(find.text('2 / 2'), findsOneWidget);
      await tester.dragFrom(at, const Offset(0, 220));
      await wait();
      expect(find.text('2 / 2'), findsNothing);
    },
  );

  testWidgets('when it couldn\'t be translated, it says so', (tester) async {
    await open(tester, 'en');
    expect(find.text('A 2D action adventure.'), findsOneWidget);
    expect(find.text('Por ahora solo está en inglés'), findsNWidgets(2));
  });
}
