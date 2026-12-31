import 'dart:math' as math;

import 'package:constelar/presentation/widgets/sky/sky_wheel.dart';
import 'package:constelar/presentation/widgets/sky/starfield.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  double between(DateTime a, DateTime b, {bool south = false}) {
    final d = SkyWheel.at(b, south: south) - SkyWheel.at(a, south: south);
    return math.atan2(math.sin(d), math.cos(d)) * 180 / math.pi;
  }

  test('fifteen degrees an hour, each half of the world its way', () {
    final ten = DateTime(2026, 6, 1, 22);
    final eleven = DateTime(2026, 6, 1, 23);
    expect(between(ten, eleven, south: true), closeTo(15.04, 0.01));
    expect(between(ten, eleven), closeTo(-15.04, 0.01));
    // Midnight, and the end of a year, are an hour like the others.
    expect(
      between(
        DateTime(2026, 12, 31, 23, 30),
        DateTime(2027, 1, 1, 0, 30),
        south: true,
      ),
      closeTo(15.04, 0.01),
    );
  });

  test('at the same hour, another sky each season and the same each year', () {
    final summer = DateTime(2026, 1, 15, 22);
    expect(
      between(summer, DateTime(2026, 1, 16, 22), south: true),
      closeTo(0.99, 0.02),
    );
    expect(
      between(summer, DateTime(2026, 4, 16, 22), south: true).abs(),
      closeTo(90, 2),
    );
    expect(
      between(summer, DateTime(2027, 1, 15, 22), south: true).abs(),
      lessThan(1),
    );
  });

  testWidgets('it never moves while it is looked at: only the next time', (
    tester,
  ) async {
    addTearDown(() => SkyHour.clock = DateTime.now);
    SkyWheel.letGo();
    var now = DateTime(2026, 6, 1, 22);
    SkyHour.clock = () => now;
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: TsukiStarfield(),
      ),
    );
    final before = TsukiTonight.turns.value.turn;
    now = DateTime(2026, 6, 2, 1);
    await tester.pump(const Duration(minutes: 4));
    await tester.pump(const Duration(seconds: 4));
    expect(TsukiTonight.turns.value.turn, before);
    // The app is opened again, hours later.
    SkyWheel.letGo();
    expect(TsukiTonight.now().turn, isNot(before));
    await tester.pumpWidget(const SizedBox());
    SkyWheel.letGo();
  });

  test('the disc covers every corner at any turn', () {
    for (final size in const [
      Size(360, 805),
      Size(800, 1280),
      Size(1280, 800),
    ]) {
      final wheel = SkyWheel(size);
      for (final corner in [
        Offset.zero,
        size.topRight(Offset.zero),
        size.bottomLeft(Offset.zero),
        size.bottomRight(Offset.zero),
      ]) {
        expect(
          (corner - wheel.hub).distance,
          lessThanOrEqualTo(wheel.reach + 1e-6),
        );
      }
      // Enough stars are made for it.
      expect(wheel.share, lessThan(4));
    }
  });

  testWidgets('the night is painted, on phones and tablets', (tester) async {
    addTearDown(() => SkyHour.clock = DateTime.now);
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final size in const [Size(360, 800), Size(1280, 800)]) {
      tester.view.physicalSize = size;
      for (final hour in [1, 13]) {
        SkyHour.clock = () => DateTime(2026, 6, 1, hour);
        await tester.pumpWidget(
          const Directionality(
            textDirection: TextDirection.ltr,
            child: TsukiStarfield(parallax: true),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}
