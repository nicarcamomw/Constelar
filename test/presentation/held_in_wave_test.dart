import 'dart:typed_data';

import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/widgets/ambiente/held_in_wave.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

/// Inicio's cards under the wave between worlds: one picture, exactly what
/// was there, live again whenever something in them changes.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));
  tearDown(() => waveCrossing.value = false);

  final whole = GlobalKey();

  Future<ByteData> pixelsOf(WidgetTester tester) async {
    late ByteData pixels;
    await tester.runAsync(() async {
      final box =
          whole.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 3);
      pixels = (await image.toByteData())!;
      image.dispose();
    });
    return pixels;
  }

  int most(ByteData a, ByteData b) {
    var most = 0;
    for (var i = 0; i < a.lengthInBytes; i++) {
      final d = (a.getUint8(i) - b.getUint8(i)).abs();
      if (d > most) most = d;
    }
    return most;
  }

  RenderHeldInWave held(WidgetTester tester) =>
      tester.renderObject<RenderHeldInWave>(find.byType(HeldInWave));

  Future<void> open(WidgetTester tester, Widget child) async {
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = const Size(900, 1800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: whole,
          child: ColoredBox(
            color: const Color(0xFF04060D),
            child: ListView(
              // Between two of the screen's pixels, as most of Inicio is.
              padding: const EdgeInsets.fromLTRB(20, 100.22, 20, 20),
              children: [
                HeldInWave(child: child),
                const SizedBox(height: 1200),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('held, it looks as it did; a change inside is seen at once', (
    tester,
  ) async {
    final text = ValueNotifier('Hollow Knight');
    await open(
      tester,
      DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0x3380B0FF),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: Color(0x5580B0FF), blurRadius: 32),
          ],
        ),
        child: SizedBox(
          height: 90,
          child: ValueListenableBuilder(
            valueListenable: text,
            builder: (_, v, _) =>
                Text(v, style: const TextStyle(color: Colors.white)),
          ),
        ),
      ),
    );
    expect(held(tester).holding, isFalse);
    final live = await pixelsOf(tester);
    waveCrossing.value = true;
    await tester.pump();
    expect(held(tester).holding, isTrue);
    // Two copies may round a color apart by one; the eye can't tell.
    expect(most(live, await pixelsOf(tester)), lessThanOrEqualTo(2));

    text.value = 'Silksong';
    await tester.pump();
    expect(held(tester).holding, isFalse);
    final changed = await pixelsOf(tester);
    expect(most(live, changed), greaterThan(60));
    waveCrossing.value = false;
    await tester.pump();
    expect(most(changed, await pixelsOf(tester)), 0);
  });

  testWidgets('scrolled under the wave, it is live: the picture held only '
      'what was in sight', (tester) async {
    await open(
      tester,
      Column(
        children: [
          for (var i = 0; i < 20; i++)
            SizedBox(height: 60, child: Text('Mundo $i')),
        ],
      ),
    );
    waveCrossing.value = true;
    await tester.pump();
    expect(held(tester).holding, isTrue);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(held(tester).holding, isFalse);
  });

  testWidgets('what changed on its own layer meanwhile is there once the wave '
      'is over', (tester) async {
    final color = ValueNotifier(const Color(0xFFFF0000));
    await open(
      tester,
      RepaintBoundary(
        child: ValueListenableBuilder(
          valueListenable: color,
          builder: (_, c, _) =>
              ColoredBox(color: c, child: const SizedBox(height: 90)),
        ),
      ),
    );
    waveCrossing.value = true;
    await tester.pump();
    color.value = const Color(0xFF00FF00);
    await tester.pump();
    waveCrossing.value = false;
    await tester.pump();
    final pixels = await pixelsOf(tester);
    const at = (130 * 3 * 900 + 150 * 3) * 4;
    expect((pixels.getUint8(at), pixels.getUint8(at + 1)), (0, 255));
  });

  testWidgets('on Inicio the cards coming in are one picture for the whole '
      'wave, and its frames lay out the switch alone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = MemoryStore();
    await store.prefs.set('language', 'es');
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
    );
    Future<void> settle() async {
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    for (final world in ['Sunny', 'Tsuki']) {
      await tester.tap(find.text(world));
      await tester.pump();
      expect(held(tester).holding, isFalse, reason: 'made ready, unseen');
      await tester.pump(const Duration(milliseconds: 8));
      await tester.pump(const Duration(milliseconds: 8));
      var lists = 0;
      debugOnProfilePaint = (r) {
        if (r is RenderSliverList) lists++;
      };
      try {
        for (var ms = 0; ms < 600; ms += 40) {
          await tester.pump(const Duration(milliseconds: 40));
          expect(ambienteWave.value, isNotNull);
          expect(held(tester).holding, isTrue, reason: '$world at $ms');
        }
      } finally {
        debugOnProfilePaint = null;
      }
      expect(lists, 0);
      await settle();
      expect(ambienteWave.value, isNull);
      expect(held(tester).holding, isFalse);
    }
    // Pages are built ahead one by one: the last one's entrance let go.
    await settle();
  });
}
