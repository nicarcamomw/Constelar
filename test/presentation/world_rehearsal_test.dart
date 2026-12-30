import 'package:constelar/core/theme/ambient_palette.dart';
import 'package:constelar/domain/ambiente/ambiente.dart';
import 'package:constelar/main.dart';
import 'package:constelar/presentation/navigation/launch_cover.dart';
import 'package:constelar/presentation/navigation/router.dart';
import 'package:constelar/presentation/navigation/steady_controller.dart';
import 'package:constelar/presentation/state/ambiente_providers.dart';
import 'package:constelar/presentation/state/sky_providers.dart';
import 'package:constelar/presentation/widgets/ambiente/ambiente_switch.dart';
import 'package:constelar/presentation/widgets/ambiente/celestial_swap.dart';
import 'package:constelar/presentation/widgets/ambiente/world_rehearsal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

const _frame = Duration(milliseconds: 16);

/// What the app shows, frame by frame: the world on screen, and how far the
/// rehearsal is.
class _Seen {
  final worlds = <Ambiente>[];
  final steps = <double?>[];

  void look(WidgetTester tester) {
    worlds.add(AmbientScope.of(tester.element(find.byType(CelestialSwap))));
    steps.add(WorldRehearsal.step.value);
  }
}

Future<ProviderContainer> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = MemoryStore();
  await store.prefs.set('language', 'es');
  await store.prefs.set('ambiente', 'tsuki');
  await tester.pumpWidget(
    ProviderScope(overrides: store.overrides, child: const ConstelarApp()),
  );
  return ProviderScope.containerOf(tester.element(find.byType(ConstelarApp)));
}

void _still(WidgetTester tester, ProviderContainer c) {
  expect(WorldRehearsal.on, isFalse);
  expect(ambienteWave.value, isNull);
  expect(ambienteOpening.value, isFalse);
  expect(c.read(rehearsedAmbienteProvider), isNull);
  expect(c.read(ambienteProvider), Ambiente.tsuki);
  expect(find.byType(RawImage).evaluate().where(_holds), isEmpty);
}

/// Whether it's the picture of the screen, over all of it.
bool _holds(Element e) =>
    e.findAncestorWidgetOfExactType<WorldRehearser>() != null;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => appRouter.go('/inicio'));
  tearDown(LaunchCover.reset);

  testWidgets('as the app opens the change is done once, there and back, '
      'under the launch screen, and nothing hears of it', (tester) async {
    LaunchCover.raise();
    final c = await _open(tester);
    final told = <Ambiente>[];
    c.listen(ambienteProvider, (_, now) => told.add(now));
    final seen = _Seen();
    for (var i = 0; i < 200 && LaunchCover.up; i++) {
      await tester.pump(_frame);
      seen.look(tester);
    }
    expect(LaunchCover.up, isFalse);
    final sunny = seen.worlds.where((a) => a == Ambiente.sunny).length;
    expect(sunny, inInclusiveRange(3, 8), reason: 'a few frames, no more');
    expect(seen.steps, containsAllInOrder([0, 0.45, 1, 0, 0.45]));
    expect(seen.worlds.last, Ambiente.tsuki);
    expect(told, isEmpty);
    expect(
      await c.read(prefsRepositoryProvider).watch('ambiente').first,
      'tsuki',
    );
    _still(tester, c);
    // And lifted, the wheel is at rest: nothing comes in.
    await tester.pump(_frame);
    _still(tester, c);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  Future<ProviderContainer> settled(WidgetTester tester) async {
    final c = await _open(tester);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return c;
  }

  void state(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);

  const out = [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ];
  const back = [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ];

  testWidgets('back from another app it\'s done again under a picture of the '
      'screen, and gone in a few frames', (tester) async {
    final c = await settled(tester);
    state(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pump(const Duration(milliseconds: 700));
    expect(WorldRehearsal.on, isFalse, reason: 'only a glance away');

    state(tester, out);
    state(tester, back);
    await tester.pump(const Duration(milliseconds: 300));
    var rehearsed = 0, uncovered = 0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(_frame);
      final other =
          AmbientScope.of(tester.element(find.byType(CelestialSwap))) !=
          Ambiente.tsuki;
      if (WorldRehearsal.on) rehearsed++;
      if ((other || WorldRehearsal.on) &&
          !find.byType(RawImage).evaluate().any(_holds)) {
        uncovered++;
      }
    }
    expect(rehearsed, inInclusiveRange(4, 8));
    expect(uncovered, 0, reason: 'never in sight');
    _still(tester, c);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a finger ends it, and the switch then answers', (tester) async {
    final c = await settled(tester);
    state(tester, out);
    state(tester, back);
    for (var i = 0; i < 60 && !WorldRehearsal.on; i++) {
      await tester.pump(_frame);
    }
    expect(WorldRehearsal.on, isTrue);
    final sunny = find.descendant(
      of: find.byType(AmbienteSwitch),
      matching: find.text('Sunny'),
    );
    final finger = await tester.startGesture(tester.getCenter(sunny.first));
    await tester.pump(_frame);
    await tester.pump(_frame);
    _still(tester, c);
    await finger.up();
    await tester.pump(_frame);
    expect(c.read(ambienteProvider), Ambiente.sunny);
    expect(ambienteWave.value, isNotNull);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(ambienteWave.value, isNull);
    expect(WorldRehearsal.on, isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a long motion doesn\'t leap over late frames, nor wait '
      'forever', (tester) async {
    final c = SteadyController.long(vsync: tester);
    addTearDown(c.dispose);
    c.animateTo(1, duration: const Duration(milliseconds: 800));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(c.value, closeTo(1 / 60 / 0.8, 0.001));
    await tester.pump(const Duration(milliseconds: 8));
    await tester.pump(const Duration(milliseconds: 60));
    expect(c.value, closeTo((2 / 60 + 0.008) / 0.8, 0.001));
    // Past a quarter of a second in all, time is time.
    await tester.pump(const Duration(milliseconds: 400));
    expect(c.value, closeTo((2 / 60 + 0.408) / 0.8, 0.001));
    await tester.pump(const Duration(milliseconds: 700));
    expect(c.status, AnimationStatus.completed);
    expect(c.value, 1);
  });
}
