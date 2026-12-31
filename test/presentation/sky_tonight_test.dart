import 'dart:math' as math;

import 'package:constelar/core/theme/tokens.dart';
import 'package:constelar/domain/logic/racha.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/widgets/racha/racha_horizon.dart';
import 'package:constelar/presentation/widgets/sky/starfield.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Tsuki follows the real sky', () {
    test('the Moon in tenths, full and new', () {
      expect(
        TsukiTonight.at(DateTime(2026, 12, 24, 23)).moon,
        greaterThan(0.9),
      );
      expect(TsukiTonight.at(DateTime(2026, 12, 9, 23)).moon, lessThan(0.1));
      final m = TsukiTonight.at(DateTime(2026, 12, 17, 23)).moon;
      expect((m * 10 - (m * 10).round()).abs(), lessThan(1e-9));
    });

    test('a shower on its nights, with its radiant', () {
      final on = TsukiTonight.at(DateTime(2026, 12, 14, 23)).shower;
      expect(on, isNotNull);
      expect(on!.radiant.dy, lessThan(0.3));
      expect(TsukiTonight.at(DateTime(2026, 12, 4, 23)).shower, isNull);
    });

    test('the same sky twice is equal (no needless repaint)', () {
      final at = DateTime(2026, 12, 14, 23, 2);
      expect(
        TsukiTonight.at(at),
        TsukiTonight.at(at.add(const Duration(minutes: 5))),
      );
    });

    test('many more meteors on a shower night, out of its radiant', () {
      const radiant = Offset(0.72, 0.13);
      const shower = (strength: 1.0, radiant: radiant);
      var ordinary = 0, showering = 0, fromRadiant = 0;
      for (var c = 0; c < 300; c++) {
        ordinary += tsukiMeteorsOf(c, null).length;
        for (final m in tsukiMeteorsOf(c, shower)) {
          showering++;
          final out = m.from - radiant;
          final cross = out.dx * m.dir.dy - out.dy * m.dir.dx;
          final dot = out.dx * m.dir.dx + out.dy * m.dir.dy;
          if (cross.abs() < 1e-6 && dot > 0) {
            fromRadiant++;
            // Short near the radiant, longer away from it.
            if (m.length <= 0.5) {
              expect(
                m.length,
                closeTo(math.min(0.5, 0.07 + out.distance * 1.15), 1e-9),
              );
            }
          }
        }
      }
      expect(showering, greaterThan(ordinary * 2.5));
      expect(fromRadiant, greaterThan(showering * 0.75));
      // Asked again, the same meteors: every frame agrees.
      expect(
        tsukiMeteorsOf(42, shower).length,
        tsukiMeteorsOf(42, shower).length,
      );
    });
  });

  group("Tsuki's sky wears the hour", () {
    SkyHour at(int h, [int m = 0]) => SkyHour.at(DateTime(2026, 1, 1, h, m));

    test('dawn, day, dusk and night, each its own light', () {
      expect(at(6, 45), SkyHour.dawn);
      expect(at(12), SkyHour.day);
      expect(at(18, 45), SkyHour.dusk);
      expect(at(23), SkyHour.night);
      expect(at(2), SkyHour.night);
    });

    test('a quarter hour is a small step, and what is written on it reads '
        'at every one', () {
      double lit(Color c) =>
          Color.alphaBlend(c, const Color(0xFF070D1C)).computeLuminance();
      var prev = at(0);
      for (var q = 1; q < 96; q++) {
        final next = at(q ~/ 4, q % 4 * 15);
        for (final (a, b) in [
          (prev.top, next.top),
          (prev.horizon, next.horizon),
          (prev.haze, next.haze),
        ]) {
          expect((a.a - b.a).abs(), lessThan(0.05), reason: '$q');
        }
        prev = next;
        // Both lights at once, where the horizon is brightest.
        final ground = Color.alphaBlend(
          next.horizon,
          Color.alphaBlend(next.haze, const Color(0xFF070D1C)),
        );
        for (final (ink, least) in [
          (AppColors.luna, 7.0),
          (AppColors.lunaFaint, 3.0),
        ]) {
          final contrast =
              (ink.computeLuminance() + 0.05) / (lit(ground) + 0.05);
          expect(contrast, greaterThan(least), reason: '$q $ink');
        }
      }
    });
  });

  group('Sunny follows the hour', () {
    test('dawn, day, sunset, dusk and night, each its own light', () {
      // The south's midsummer: the sun goes down near nine.
      SunnyHour at(int h, [int m = 0]) =>
          SunnyHour.at(DateTime(2026, 12, 21, h, m), south: true);
      expect(at(6, 30), SunnyHour.dawn);
      expect(at(14), SunnyHour.day);
      expect(at(20, 45), SunnyHour.sunset);
      expect(at(2), SunnyHour.night);
    });

    test('the sun sets later in summer, each half of the world its own', () {
      final june = DateTime(2026, 6, 21), december = DateTime(2026, 12, 21);
      expect(SunnyHour.sunAt(june).down, 20.75);
      expect(SunnyHour.sunAt(december).down, 17.75);
      expect(SunnyHour.sunAt(june, south: true).down, 17.75);
      expect(SunnyHour.sunAt(december, south: true).down, 20.75);
    });

    test('what is written on it reads at every hour', () {
      for (var q = 0; q < 96; q++) {
        final hour = SunnyHour.at(
          DateTime(2026, 12, 21, q ~/ 4, q % 4 * 15),
          south: true,
        );
        // The horizon, where the sunset is brightest.
        var ground = const Color(0xFF24100D);
        for (final light in [
          SunnyColors.solDeep.withValues(alpha: 0.14),
          hour.low,
          hour.rise,
          hour.shade,
        ]) {
          ground = Color.alphaBlend(light, ground);
        }
        for (final (ink, least) in [
          (AppColors.luna, 4.5),
          (AppColors.lunaFaint, 3.0),
        ]) {
          final contrast =
              (Color.alphaBlend(ink, ground).computeLuminance() + 0.05) /
              (ground.computeLuminance() + 0.05);
          expect(contrast, greaterThan(least), reason: '$q $ink');
        }
      }
    });

    testWidgets('its dust is further round each hour, never as it is looked '
        'at', (tester) async {
      addTearDown(() => SkyHour.clock = DateTime.now);
      final nine = DateTime(2026, 6, 1, 9);
      double between(Duration d) =>
          SunnyHour.spinAt(nine.add(d)) - SunnyHour.spinAt(nine);
      expect(between(Duration.zero), 0);
      expect(between(const Duration(hours: 1)).abs(), greaterThan(0.2));
      expect(between(const Duration(days: 1)), closeTo(0, 1e-9));

      SunnyHour.letGo();
      SkyHour.clock = () => nine;
      final before = SunnyHour.turns.value.spin;
      SkyHour.clock = () => nine.add(const Duration(hours: 1));
      expect(SunnyHour.turns.value.spin, before);
      SunnyHour.letGo();
      expect(SunnyHour.turns.value.spin, isNot(before));
      SunnyHour.letGo();
    });

    test('a quarter hour never moves it much', () {
      var prev = SunnyHour.at(DateTime(2026, 1, 1));
      for (var q = 1; q < 96; q++) {
        final next = SunnyHour.at(
          DateTime(2026, 1, 1).add(Duration(minutes: 15 * q)),
        );
        expect((next.sun - prev.sun).abs(), lessThan(0.22));
        expect((next.stars - prev.stars).abs(), lessThan(0.22));
        for (final (a, b) in [
          (prev.veil, next.veil),
          (prev.shade, next.shade),
          (prev.low, next.low),
          (prev.rise, next.rise),
        ]) {
          expect((a.a - b.a).abs(), lessThan(0.1), reason: '$q');
        }
        prev = next;
      }
    });

    test('the same quarter hour is the same light', () {
      expect(
        SunnyHour.at(DateTime(2026, 1, 1, 7, 16)),
        SunnyHour.at(DateTime(2026, 1, 1, 7, 29)),
      );
    });
  });

  group('the streak horizon', () {
    test('grows fast at first, slower after, whole at a hundred days', () {
      final a = HorizonPainter.grownOf(1);
      final b = HorizonPainter.grownOf(7);
      final c = HorizonPainter.grownOf(30);
      expect(a, lessThan(b));
      expect(b, lessThan(c));
      expect(b - a, greaterThan(HorizonPainter.grownOf(37) - c));
      expect(HorizonPainter.grownOf(100), 1);
      expect(HorizonPainter.grownOf(400), 1);
    });

    Future<void> pump(WidgetTester tester, Racha racha, DateTime now) =>
        tester.pumpWidget(
          ProviderScope(
            overrides: [
              rachaProvider.overrideWithValue(racha),
              clockProvider.overrideWithValue(() => now),
            ],
            child: const MaterialApp(home: Stack(children: [RachaHorizon()])),
          ),
        );

    Racha racha(int days, {bool today = true}) => Racha(
      length: days,
      best: days,
      start: DateTime(2026, 12, 1),
      today: today,
    );

    testWidgets('nothing without a streak', (tester) async {
      await pump(tester, Racha.none, DateTime(2026, 12, 9, 21));
      expect(find.byType(HorizonGlow), findsNothing);
    });

    testWidgets('lit: still, no frames asked', (tester) async {
      await pump(tester, racha(9), DateTime(2026, 12, 9, 21));
      expect(find.byType(HorizonGlow), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(HorizonGlow),
          matching: find.byType(AnimatedBuilder),
        ),
        findsNothing,
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('late and today unlit: it breathes', (tester) async {
      await pump(tester, racha(9, today: false), DateTime(2026, 12, 9, 21));
      expect(
        find.descendant(
          of: find.byType(HorizonGlow),
          matching: find.byType(AnimatedBuilder),
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 1));
      // Lit at last: it settles and stops asking for frames.
      await pump(tester, racha(10), DateTime(2026, 12, 9, 21));
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(HorizonGlow),
          matching: find.byType(AnimatedBuilder),
        ),
        findsNothing,
      );
    });

    testWidgets('early in the day, unlit: dim but still', (tester) async {
      await pump(tester, racha(9, today: false), DateTime(2026, 12, 9, 10));
      expect(
        find.descendant(
          of: find.byType(HorizonGlow),
          matching: find.byType(AnimatedBuilder),
        ),
        findsNothing,
      );
    });
  });
}
