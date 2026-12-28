import 'dart:ui' as ui;

import 'package:constelar/presentation/widgets/sky/celestial.dart';
import 'package:constelar/presentation/widgets/sky/sky_clock.dart';
import 'package:constelar/presentation/widgets/sky/sky_parallax.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sun.dart';
import 'package:constelar/presentation/widgets/sky/tsuki_moon.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a drag turns the body and lets it coast; a tap sends a wave', (
    tester,
  ) async {
    final clock = SkyClock(const TestVSync());
    final motion = CelestialMotion(clock, speed: 0);
    motion.drag(0.5);
    expect(motion.angle, closeTo(0.5, 1e-9));

    motion.release(3);
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final coasted = motion.angle;
    expect(coasted, greaterThan(0.5), reason: 'it keeps turning after a fling');
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final stopped = motion.angle;
    await tester.pump(const Duration(seconds: 1));
    expect(motion.angle, closeTo(stopped, 0.01), reason: 'and slows to rest');

    expect(motion.pulse, 0);
    motion.touch(const Offset(3, 4));
    expect(motion.origin.distance, closeTo(1, 1e-9), reason: 'from the edge');
    expect(motion.touches, 1);
    await tester.pump(const Duration(milliseconds: 100));
    expect(motion.pulse, greaterThan(0));
    expect(motion.wave, greaterThan(0));
    await tester.pump(const Duration(seconds: 2));
    expect(motion.pulse, 0, reason: 'the wave has left');
    motion.dispose();
    clock.dispose();
  });

  testWidgets('coasting after a drag moves on every frame, not on the '
      "sky's 30 a second", (tester) async {
    final clock = SkyClock(const TestVSync());
    final motion = CelestialMotion(clock, speed: 0);
    await tester.pump(const Duration(milliseconds: 40));
    var redraws = 0;
    motion.addListener(() => redraws++);
    motion.release(3);
    final angles = <double>[];
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 8));
      angles.add(motion.angle);
    }
    // At 120 frames a second (8 ms each), every frame turns it further.
    for (var i = 1; i < angles.length; i++) {
      expect(angles[i], greaterThan(angles[i - 1]), reason: 'frame $i');
    }
    expect(redraws, greaterThanOrEqualTo(28));

    // Once it has stopped, it rests on the clock again: nothing more asked.
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    redraws = 0;
    await tester.pump(const Duration(milliseconds: 8));
    await tester.pump(const Duration(milliseconds: 8));
    expect(redraws, 0);
    motion.dispose();
    clock.dispose();
  });

  testWidgets('a drag turns the face the way the finger goes', (tester) async {
    Future<double> turnAfter(Offset by) async {
      final clock = SkyClock(const TestVSync());
      final motion = CelestialMotion(clock, speed: 0);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: CelestialGestures(
              motion: motion,
              radius: 50,
              label: 'body',
              enabled: true,
              child: const SizedBox.square(dimension: 220),
            ),
          ),
        ),
      );
      final center = tester.getCenter(find.byType(SizedBox));
      await tester.dragFrom(center, by);
      final a = motion.angle;
      motion.dispose();
      clock.dispose();
      return a;
    }

    // A globe's face moves left as it turns forward: a drag to the right
    // turns it back.
    expect(await turnAfter(const Offset(80, 0)), lessThan(0));
  });

  testWidgets('with reduced motion a tap sends no wave', (tester) async {
    final clock = SkyClock(const TestVSync())..still = true;
    final motion = CelestialMotion(clock, speed: 0);
    motion.touch();
    await tester.pump(const Duration(milliseconds: 100));
    expect(motion.pulse, 0);
    motion.dispose();
    clock.dispose();
  });

  testWidgets('the GPU moon and sun draw, and answer a tap and a drag', (
    tester,
  ) async {
    await tester.runAsync(CelestialShaders.load);
    // Where the test runner can't load GPU programs, the canvas versions
    // stand in: draw them the same way.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TsukiMoon(size: 120, interactive: true),
              SunnySun(size: 120, interactive: true),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(TsukiMoon));
    await tester.drag(find.byType(SunnySun), const Offset(80, 0));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
    // A list moving under them: their faces are kept and laid down.
    for (var i = 0; i < 6; i++) {
      SkyParallax.moved();
      await tester.pump(const Duration(milliseconds: 34));
    }
    expect(tester.takeException(), isNull);
    debugPrint(
      'shaders: tsuki=${CelestialShaders.tsuki != null} '
      'sunny=${CelestialShaders.sunny != null}',
    );
  });

  testWidgets('every look draws, from the NASA pictures', (tester) async {
    final plasma = SolarLoop.of(SunnyLook.plasma);
    final dorado = SolarLoop.of(SunnyLook.dorado);
    await tester.runAsync(() async {
      await CelestialShaders.load();
      // No Sun comes with the programs: the Ciclo shown is primed as the
      // app opens, another as it's asked for.
      await plasma.prime();
      await dorado.prime();
    });
    expect(CelestialShaders.tsukiMaps(), isNotNull);
    expect(dorado.ready, isTrue);
    expect(plasma.ready, isTrue);
    // The visible Sun wears the 304 Å time-lapse, in its own colors.
    expect(SolarLoop.of(SunnyLook.visible), same(plasma));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                for (final look in TsukiLook.values)
                  TsukiMoon(size: 60, look: look),
                for (final look in SunnyLook.values)
                  SunnySun(size: 60, look: look),
              ],
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets("the Sun's time-lapse plays forward and back, each frame "
      'decoded once, small, and kept', (tester) async {
    final loop = SolarLoop.of(SunnyLook.dorado);
    await tester.runAsync(loop.prime);
    final seen = <ui.Image>{};
    await tester.runAsync(() async {
      // Walk the whole loop, both ways, letting each next frame decode.
      for (var step = 0; step <= 2 * loop.count; step++) {
        final t = (step + 0.5) * SolarLoop.secondsPerFrame;
        loop.at(t);
        await Future<void>.delayed(const Duration(milliseconds: 60));
        final (face, next, mix) = loop.at(t)!;
        expect(mix, inInclusiveRange(0.0, 1.0));
        seen
          ..add(face)
          ..add(next);
      }
    });
    // Every frame, and each one only once: going back reuses them.
    expect(seen.length, loop.count);
    expect(seen.every((i) => !i.debugDisposed), isTrue);
    expect(seen.every((i) => i.width <= SolarLoop.width), isTrue);
  });

  testWidgets('seen again after a while out of sight, it goes on from where '
      'it was left, no leap', (tester) async {
    final seen = ValueNotifier(true);
    addTearDown(seen.dispose);
    late CelestialMotion motion;
    late SkyClock clock;
    await tester.pumpWidget(
      ValueListenableBuilder(
        valueListenable: seen,
        builder: (context, on, _) => TickerMode(
          enabled: on,
          child: _Spinner((c, m) {
            clock = c;
            motion = m;
          }),
        ),
      ),
    );
    Future<void> run(int frames) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    await run(60);
    expect(clock.t, greaterThan(0.5));
    seen.value = false;
    await run(2);
    final left = motion.angle;
    await run(600);
    seen.value = true;
    await run(2);
    expect(motion.angle, closeTo(left, 0.1), reason: 'not ten seconds on');
    final back = motion.angle;
    await run(30);
    expect(motion.angle, greaterThan(back + 0.3), reason: 'and it turns');
  });

  testWidgets('while a list moves its face holds still, and then goes on from '
      'there; while the worlds trade places it turns', (tester) async {
    final clock = SkyClock(const TestVSync());
    final motion = CelestialMotion(clock, speed: 1);
    Future<void> run(int frames, [VoidCallback? each]) async {
      for (var i = 0; i < frames; i++) {
        each?.call();
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    await run(20);
    final start = motion.angle;
    await run(60, SkyParallax.moved);
    expect(motion.angle, closeTo(start, 0.05));
    // The list at rest (told by a real clock).
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 140)),
    );
    await run(2);
    expect(motion.angle, closeTo(start, 0.1), reason: 'no leap');
    await run(30, () => SkyParallax.busyFor(const Duration(seconds: 1)));
    expect(motion.angle, greaterThan(start + 0.35));
    motion.dispose();
    clock.dispose();
  });

  testWidgets('spun and left rolling, it keeps rolling as a list scrolls; '
      'left still, it is only laid', (tester) async {
    // Its pictures too: without them the sun is the drawn one, which moves on
    // every frame.
    await tester.runAsync(() async {
      await CelestialShaders.load();
      await SolarLoop.of(SunnyLook.dorado).prime();
    });
    if (CelestialShaders.sunny == null) return;
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SunnySun(size: 120, interactive: true, dust: false),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final boundary = tester.renderObject(
      find
          .descendant(
            of: find.byType(SunnySun),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    ) as RenderRepaintBoundary;
    Future<List<int>> shot() async => (await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData();
      image.dispose();
      return data!.buffer.asUint8List().toList();
    }))!;
    Future<(List<int>, List<int>)> scroll() async {
      final shots = <List<int>>[];
      for (var i = 0; i < 8; i++) {
        SkyParallax.moved();
        await tester.pump(const Duration(milliseconds: 16));
        if (i == 1 || i == 7) shots.add(await shot());
      }
      return (shots[0], shots[1]);
    }

    // Left still: the list moves, its face is a picture held as it was.
    final (stillA, stillB) = await scroll();
    expect(listEquals(stillA, stillB), isTrue);
    // Spun: it rolls on under the moving list.
    await tester.fling(find.byType(SunnySun), const Offset(-120, 0), 1500);
    final (rollA, rollB) = await scroll();
    expect(listEquals(rollA, rollB), isFalse);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('its light lets go of each picture as it draws the next, and a '
      'rebuild draws nothing again', (tester) async {
    await tester.runAsync(() async {
      await CelestialShaders.load();
      await SolarLoop.of(SunnyLook.dorado).prime();
    });
    if (CelestialShaders.sunny == null) return;
    late StateSetter rebuild;
    var pad = 0.0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, set) {
            rebuild = set;
            return Padding(
              padding: EdgeInsets.only(top: pad),
              // Made anew on each build, as Inicio's is.
              // ignore: prefer_const_constructors
              child: Center(child: SunnySun(size: 120, dust: false)),
            );
          },
        ),
      ),
    );
    CelestialPictures pictures() => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(SunnySun),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((p) => p.painter)
        .whereType<CelestialShaderPainter>()
        .single
        .pictures;
    ui.Shader? light() => pictures().light;
    final seen = <ui.Shader>{};
    var both = 0, bands = 0;
    for (var i = 0; i < 40; i++) {
      final before = (light(), pictures().bandsDrawn);
      await tester.pump(const Duration(milliseconds: 16));
      if (light() case final l?) seen.add(l);
      if (i == 0) continue;
      final drawn = pictures().bandsDrawn - before.$2;
      bands += drawn;
      if (drawn > 0 && light() != before.$1) both++;
    }
    expect(bands, greaterThan(15), reason: 'its face goes on turning');
    expect(both, 0, reason: 'never its light and its face on one frame');
    expect(seen.length, greaterThan(3), reason: 'it goes on being drawn');
    expect(seen.where((l) => !l.debugDisposed), [light()]);

    // Held while a list moves; a rebuild then leaves it as it is.
    SkyParallax.moved();
    await tester.pump(const Duration(milliseconds: 16));
    final held = light();
    for (var i = 0; i < 3; i++) {
      SkyParallax.moved();
      rebuild(() => pad += 1);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(light(), same(held));

    await tester.pumpWidget(const SizedBox());
    expect(held!.debugDisposed, isTrue, reason: 'gone with the sun');
    expect(tester.takeException(), isNull);
  });
}

/// A body's clock and motion, in the tree: hidden with it.
class _Spinner extends StatefulWidget {
  const _Spinner(this.made);
  final void Function(SkyClock clock, CelestialMotion motion) made;

  @override
  State<_Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<_Spinner> with TickerProviderStateMixin {
  late final _clock = SkyClock(this);
  late final _motion = CelestialMotion(_clock, speed: 1);

  @override
  void initState() {
    super.initState();
    widget.made(_clock, _motion);
  }

  @override
  void dispose() {
    _motion.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}
