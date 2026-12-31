import 'package:constelar/presentation/widgets/sky/sky_clock.dart';
import 'package:constelar/presentation/widgets/sky/sky_parallax.dart';
import 'package:constelar/presentation/widgets/sky/sky_turns.dart';
import 'package:constelar/presentation/widgets/sky/starfield.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the light turns for every page at once, never while the '
      'screen moves', (tester) async {
    // Untouched for long enough, by the real clock the sky keeps (it
    // starts counting as it's first asked).
    SkyClock.quiet;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2100)),
    );
    var hour = 1;
    final turns = SkyTurns<int>(() => hour);
    expect(turns.value, 1);
    var told = 0;
    void listen() => told++;
    void other() {}
    turns
      ..addListener(listen)
      ..addListener(other);

    hour = 2;
    // A page opened now wears the light the others do.
    expect(turns.value, 1);
    // A list moving as its time comes: it waits.
    SkyParallax.busyFor(const Duration(milliseconds: 300));
    await tester.pump(const Duration(minutes: 3));
    expect((turns.value, told), (1, 0));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 450)),
    );
    await tester.pump(const Duration(seconds: 2));
    expect((turns.value, told), (2, 1));

    // Nobody following: nothing left ticking, and read afresh.
    turns
      ..removeListener(listen)
      ..removeListener(other);
    hour = 3;
    expect(turns.value, 3);
  });

  testWidgets('what changes unseen does so as the app comes back, and only '
      'after long enough away', (tester) async {
    for (final (long, moved) in [
      (Duration.zero, true),
      (const Duration(minutes: 10), false),
    ]) {
      var turn = 1, back = 0;
      final turns = SkyTurns<int>(() => turn, long: long, onBack: () => back++);
      void listen() {}
      turns.addListener(listen);
      turn = 2;
      for (final s in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      expect((turns.value, back), moved ? (2, 1) : (1, 0));
      turns.removeListener(listen);
    }
  });

  testWidgets('both skies follow the hour', (tester) async {
    addTearDown(() => SkyHour.clock = DateTime.now);
    SkyHour.clock = () => DateTime(2026, 12, 27, 12);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(children: [TsukiStarfield(), SunnySky()]),
      ),
    );
    expect(SunnyHour.turns.value.sun, SunnyHour.day.sun);
    final noon = TsukiTonight.turns.value;
    SkyHour.clock = () => DateTime(2026, 12, 27, 23);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2100)),
    );
    await tester.pump(const Duration(minutes: 3));
    await tester.pump(const Duration(seconds: 2));
    expect(SunnyHour.turns.value.sun, SunnyHour.night.sun);
    expect(TsukiTonight.turns.value, isNot(noon));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
