import 'dart:ui' as ui;

import 'package:constelar/presentation/navigation/launch_cover.dart';
import 'package:constelar/presentation/navigation/warm_tab.dart';
import 'package:constelar/presentation/screens/explore/sunny_explore_screen.dart';
import 'package:constelar/presentation/screens/explore/tsuki_explore_screen.dart';
import 'package:constelar/presentation/screens/library/library_screen.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_library_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_search_screen.dart';
import 'package:constelar/presentation/widgets/explore/explore_parts.dart';
import 'package:constelar/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

Future<ui.Image> _mark() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawCircle(const Offset(4, 4), 4, Paint());
  return recorder.endRecording().toImage(8, 8);
}

bool _covered(WidgetTester tester) =>
    find
        .byType(AbsorbPointer)
        .evaluate()
        .any((e) => e.findAncestorWidgetOfExactType<LaunchCover>() != null) &&
    find
        .descendant(
          of: find.byType(LaunchCover),
          matching: find.byType(CustomPaint),
        )
        .evaluate()
        .isNotEmpty;

void main() {
  tearDown(LaunchCover.reset);

  testWidgets('under it the first seconds\' work is done, each on a frame '
      'of its own and in order; then it fades and Inicio is there', (
    tester,
  ) async {
    LaunchCover.markForTest = await tester.runAsync(_mark);
    LaunchCover.raise();
    expect(LaunchCover.up, isTrue);
    final done = <String>[];
    final frames = <int>[];
    var frame = 0;
    void job(String name) {
      done.add(name);
      frames.add(frame);
    }

    LaunchCover.during(11, () => job('tab 1'), otherwise: Duration.zero);
    LaunchCover.during(0, () => job('skies'), otherwise: Duration.zero);
    LaunchCover.during(10, () => job('tab 0'), otherwise: Duration.zero);
    await tester.pumpWidget(
      const MaterialApp(home: LaunchCover(child: _Inicio())),
    );
    final inicio = tester.state(find.byType(_Inicio));
    expect(_covered(tester), isTrue);
    for (var i = 0; i < 8; i++) {
      frame++;
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(done, ['skies', 'tab 0', 'tab 1']);
    expect(frames.toSet().length, 3, reason: 'one a frame');
    // Lifted: touches pass, Inicio's entrance isn't asked for.
    expect(LaunchCover.up, isFalse);
    await tester.pump(const Duration(milliseconds: 500));
    expect(_covered(tester), isFalse);
    expect(find.text('Inicio'), findsOneWidget);
    expect(
      tester.state(find.byType(_Inicio)),
      same(inicio),
      reason: 'the app under it kept, not built again as it goes',
    );
  });

  testWidgets('a step too long: it goes anyway, and what\'s left is done '
      'later, apart', (tester) async {
    LaunchCover.markForTest = await tester.runAsync(_mark);
    LaunchCover.raise();
    final done = <String>[];
    // A picture that never arrives keeps it waiting.
    final never = ImageStreamCompleterHandleHolder();
    addTearDown(never.dispose);
    await tester.pumpWidget(
      const MaterialApp(home: LaunchCover(child: Text('Inicio'))),
    );
    never.start();
    LaunchCover.during(20, () => done.add('late'), otherwise: Duration.zero);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(LaunchCover.up, isTrue);
    await tester.pump(LaunchCover.longest);
    expect(LaunchCover.up, isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(done, ['late']);
    expect(_covered(tester), isFalse);
  });

  testWidgets('a page built ahead under it (Perfil) is built and drawn '
      'once, still, and let go before it lifts', (tester) async {
    LaunchCover.markForTest = await tester.runAsync(_mark);
    LaunchCover.raise();
    final seen = <bool>[];
    var drawn = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: LaunchCover(
          child: Stack(
            children: [
              const Text('Inicio'),
              WarmUnderCover(
                order: 20,
                child: Builder(
                  builder: (context) {
                    seen.add(TickerMode.valuesOf(context).enabled);
                    return CustomPaint(painter: _Drawn(() => drawn++));
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(seen, isEmpty, reason: 'not on the first frame: its own');
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(seen, [false], reason: 'built once, its tickers stopped');
    expect(drawn, 1, reason: 'the GPU has met it');
    expect(LaunchCover.up, isFalse);
    expect(find.byType(WarmUnderCover), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is _Drawn,
        skipOffstage: false,
      ),
      findsNothing,
    );
  });

  testWidgets('it leaves both worlds of every tab built, and Explorar with '
      'its rows', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    LaunchCover.markForTest = await tester.runAsync(_mark);
    LaunchCover.raise();
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await store.prefs.set('ambiente', 'tsuki');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    var rehearsed = false;
    for (var i = 0; i < 180 && LaunchCover.up; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      rehearsed |= LaunchCover.rehearsing.value;
    }
    expect(LaunchCover.up, isFalse, reason: 'done before its time is up');
    expect(rehearsed, isTrue);
    expect(LaunchCover.rehearsing.value, isFalse);
    for (final page in [
      LibraryScreen,
      MovieLibraryScreen,
      SearchScreen,
      MovieSearchScreen,
      TsukiExploreScreen,
      SunnyExploreScreen,
    ]) {
      expect(find.byType(page, skipOffstage: false), findsOne, reason: '$page');
      expect(find.byType(page), findsNothing, reason: '$page');
    }
    expect(
      find.descendant(
        of: find.byType(TsukiExploreScreen, skipOffstage: false),
        matching: find.byType(ExploreHeroCard, skipOffstage: false),
        skipOffstage: false,
      ),
      findsWidgets,
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('with no cover, nothing is built ahead', (tester) async {
    var built = false;
    await tester.pumpWidget(
      MaterialApp(
        home: LaunchCover(
          child: WarmUnderCover(
            order: 20,
            child: Builder(
              builder: (_) {
                built = true;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(built, isFalse);
  });

  testWidgets('with no cover (the login first), work goes as before', (
    tester,
  ) async {
    final done = <String>[];
    LaunchCover.during(
      0,
      () => done.add('skies'),
      otherwise: const Duration(seconds: 2),
    );
    await tester.pumpWidget(
      const MaterialApp(home: LaunchCover(child: Text('Inicio'))),
    );
    expect(_covered(tester), isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(done, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(done, ['skies']);
  });
}

/// Says each time it's drawn.
class _Drawn extends CustomPainter {
  _Drawn(this.told);
  final VoidCallback told;

  @override
  void paint(Canvas canvas, Size size) => told();

  @override
  bool shouldRepaint(_Drawn old) => false;
}

/// An image in the cache that's still loading, for as long as it's held.
class ImageStreamCompleterHandleHolder {
  ImageStreamCompleterHandle? _handle;

  void start() {
    final completer = _Never();
    PaintingBinding.instance.imageCache.putIfAbsent('never', () => completer);
    _handle = completer.keepAlive();
  }

  void dispose() {
    _handle?.dispose();
    PaintingBinding.instance.imageCache.clear();
  }
}

class _Never extends ImageStreamCompleter {}

class _Inicio extends StatefulWidget {
  const _Inicio();

  @override
  State<_Inicio> createState() => _InicioState();
}

class _InicioState extends State<_Inicio> {
  @override
  Widget build(BuildContext context) => const Text('Inicio');
}
