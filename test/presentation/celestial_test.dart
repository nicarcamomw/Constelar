import 'dart:ui' as ui;

import 'package:constelar/presentation/widgets/sky/celestial.dart';
import 'package:constelar/presentation/widgets/sky/sky_clock.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sun.dart';
import 'package:constelar/presentation/widgets/sky/tsuki_moon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a drag turns the body and lets it coast; a tap sends a wave', (
    tester,
  ) async {
    final clock = SkyClock(const TestVSync());
    final motion = CelestialMotion(clock, speed: 0);
    motion.drag(50, 100);
    expect(motion.angle, closeTo(0.5, 1e-9));

    motion.release(300, 100);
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
    motion.touch();
    await tester.pump(const Duration(milliseconds: 100));
    expect(motion.pulse, greaterThan(0));
    expect(motion.wave, greaterThan(0));
    await tester.pump(const Duration(seconds: 2));
    expect(motion.pulse, 0, reason: 'the wave has left');
    motion.dispose();
    clock.dispose();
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
    debugPrint(
      'shaders: tsuki=${CelestialShaders.tsuki != null} '
      'sunny=${CelestialShaders.sunny != null}',
    );
  });

  testWidgets('every look draws, from the NASA pictures', (tester) async {
    final plasma = SolarLoop.of(SunnyLook.plasma)!;
    await tester.runAsync(() async {
      await CelestialShaders.load();
      // The plasma Sun isn't loaded at start: asking for it fetches it.
      expect(plasma.ready, isFalse);
      await plasma.prime();
    });
    expect(CelestialShaders.tsukiMaps(), isNotNull);
    expect(SolarLoop.of(SunnyLook.dorado)!.ready, isTrue);
    expect(plasma.ready, isTrue);
    expect(SolarLoop.of(SunnyLook.visible), isNull);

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

  testWidgets("the Sun's time-lapse plays forward and back, a few frames "
      'decoded at a time', (tester) async {
    final loop = SolarLoop.of(SunnyLook.dorado)!;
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
    expect(
      seen.length,
      greaterThan(loop.count),
      reason: 'it went through every frame (dropping and decoding again)',
    );
    // Frames dropped are disposed; at most [SolarLoop.keep] stay.
    final alive = seen.where((i) => !i.debugDisposed).length;
    expect(alive, lessThanOrEqualTo(SolarLoop.keep));
  });
}
