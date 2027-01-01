import 'package:constelar/presentation/navigation/hands_off.dart';
import 'package:constelar/presentation/navigation/launch_cover.dart';
import 'package:constelar/presentation/navigation/phone_launch.dart';
import 'package:constelar/presentation/navigation/warm_tab.dart';
import 'package:constelar/presentation/screens/explore/sunny_explore_screen.dart';
import 'package:constelar/presentation/screens/explore/tsuki_explore_screen.dart';
import 'package:constelar/presentation/screens/library/library_screen.dart';
import 'package:constelar/presentation/screens/search/search_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_library_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_search_screen.dart';
import 'package:constelar/presentation/widgets/explore/explore_parts.dart';
import 'package:constelar/presentation/widgets/net_image.dart';
import 'package:constelar/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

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
  tearDown(() {
    LaunchCover.reset();
    PhoneLaunch.pretend(stays: false);
  });

  testWidgets('under it the first seconds\' work is done, each on a frame '
      'of its own and in order; then it fades and Inicio is there', (
    tester,
  ) async {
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
    LaunchCover.raise();
    final done = <String>[];
    // Work that never ends.
    void more() {
      if (LaunchCover.up) {
        LaunchCover.during(10, more, otherwise: Duration.zero);
      }
    }

    more();
    await tester.pumpWidget(
      const MaterialApp(home: LaunchCover(child: Text('Inicio'))),
    );
    LaunchCover.during(20, () => done.add('late'), otherwise: Duration.zero);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(LaunchCover.up, isTrue);
    await tester.pump(LaunchCover.longest);
    expect(LaunchCover.up, isFalse);
    // One at a time, once the opening is over.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(done, ['late']);
    expect(_covered(tester), isFalse);
  });

  group('the pictures it waits for', () {
    /// How long it stays up with a cover on its way at [at].
    Future<Duration> up(
      WidgetTester tester,
      Widget Function(Widget cover) at,
    ) async {
      final cache = PaintingBinding.instance.imageCache..clear();
      addTearDown(cache.clear);
      const url = 'https://images.igdb.com/never.jpg';
      // Known at once: nothing of it is really asked for.
      NetImage.providerFor(url, null)
          .obtainKey(ImageConfiguration.empty)
          .then((key) => cache.putIfAbsent(key, _Never.new));
      LaunchCover.raise();
      await tester.pumpWidget(
        MaterialApp(
          home: LaunchCover(
            key: UniqueKey(),
            child: at(const NetImage(url: url, width: 90, height: 120)),
          ),
        ),
      );
      var waited = Duration.zero;
      const frame = Duration(milliseconds: 16);
      while (LaunchCover.up && waited < LaunchCover.longest) {
        await tester.pump(frame);
        waited += frame;
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      return waited;
    }

    testWidgets('one seen on Inicio, for a moment only', (tester) async {
      final waited = await up(tester, (cover) => Center(child: cover));
      expect(waited, greaterThanOrEqualTo(LaunchCover.pictures));
      expect(waited.inMilliseconds, lessThan(600));
    });

    testWidgets('none of the other tabs, of the other world or further down', (
      tester,
    ) async {
      for (final at in <Widget Function(Widget)>[
        (cover) => TickerMode(enabled: false, child: cover),
        (cover) => Offstage(child: cover),
        (cover) =>
            Stack(children: [Positioned(left: 0, top: 900, child: cover)]),
      ]) {
        expect((await up(tester, at)).inMilliseconds, lessThan(100));
      }
    });
  });

  testWidgets('what the phone is told waits for the app to be open and '
      'still, or gone to the back', (tester) async {
    for (final away in [false, true]) {
      LaunchCover.raise();
      var told = false;
      LaunchCover.calm.then((_) => told = true);
      await tester.pumpWidget(
        MaterialApp(
          home: LaunchCover(key: UniqueKey(), child: const _Inicio()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 16));
      void go(List<AppLifecycleState> states) =>
          states.forEach(tester.binding.handleAppLifecycleStateChanged);
      if (away) {
        go([AppLifecycleState.inactive, AppLifecycleState.hidden]);
        await tester.pump(const Duration(milliseconds: 1));
        expect(told, isTrue, reason: 'nobody looking');
        go([AppLifecycleState.inactive, AppLifecycleState.resumed]);
      } else {
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(LaunchCover.up, isFalse);
        expect(told, isFalse, reason: 'opening');
        expect(BigMoves.on, isTrue);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 100));
        expect(BigMoves.on, isFalse);
        expect(told, isFalse, reason: 'just open');
      }
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      expect(told, isTrue);
    }
    // With nothing opening, at once.
    LaunchCover.reset();
    var now = false;
    LaunchCover.calm.then((_) => now = true);
    await tester.pump();
    expect(now, isTrue);
  });

  testWidgets('a page built ahead under it (Perfil) is built and drawn '
      'once, still, and let go before it lifts', (tester) async {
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

  group('over the phone\'s own launch screen', () {
    const channel = MethodChannel('constelar/launch');

    /// The phone says how its launch screen is; what the app answers.
    Future<Object?> shown(WidgetTester tester, Map<String, num>? how) async {
      Object? said;
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall('shown', how)),
        (reply) => said = channel.codec.decodeEnvelope(reply!),
      );
      return said;
    }

    void phone(WidgetTester tester, VoidCallback letGo) {
      // Pictures another test left on their way: it'd wait for them.
      PaintingBinding.instance.imageCache.clear();
      LaunchCover.watch = () => tester.binding.clock.stopwatch();
      PhoneLaunch.pretend(stays: true);
      LaunchCover.raise();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method == 'letGo') letGo();
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
    }

    testWidgets('it stays until all is ready and the eclipse has arrived; '
        'then it goes, and only then the app opens', (tester) async {
      var gone = false;
      phone(tester, () => gone = true);
      await tester.pumpWidget(
        const MaterialApp(home: LaunchCover(child: _Inicio())),
      );
      expect(
        await shown(tester, {'ms': 600, 'x': 1200, 'y': 900, 'width': 576}),
        isTrue,
        reason: 'the app takes it from there',
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(gone, isFalse, reason: 'still arriving');
      expect(LaunchCover.up, isTrue);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(gone, isTrue);
      expect(LaunchCover.up, isFalse);
      await tester.pump(const Duration(seconds: 1));
      expect(_covered(tester), isFalse);
    });

    testWidgets('under it, nobody sees the app: the work goes by tens, and '
        'only what\'s drawn keeps a frame of its own', (tester) async {
      phone(tester, () {});
      final frames = <int, int>{};
      var frame = 0;
      for (final order in [0, 5, 6, 10, 11, 90, 91]) {
        LaunchCover.during(
          order,
          () => frames[order] = frame,
          otherwise: Duration.zero,
        );
      }
      await tester.pumpWidget(
        const MaterialApp(home: LaunchCover(child: _Inicio())),
      );
      await shown(tester, {'ms': 100, 'x': 1200, 'y': 900, 'width': 576});
      for (var i = 0; i < 6; i++) {
        frame++;
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect({
        for (final o in [0, 5, 6]) frames[o],
      }, hasLength(1));
      expect({
        for (final o in [10, 11]) frames[o],
      }, hasLength(1));
      expect(
        {
          for (final o in [0, 10, 90, 91]) frames[o],
        },
        hasLength(4),
        reason: '$frames',
      );
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
    });

    testWidgets('told late, the app rests under it and draws nothing of its '
        'own until it goes', (tester) async {
      var gone = false;
      phone(tester, () => gone = true);
      await tester.pumpWidget(
        const MaterialApp(home: LaunchCover(child: _Inicio())),
      );
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        tester.binding.hasScheduledFrame,
        isTrue,
        reason: 'with no word of it, it arrives in the app',
      );
      await shown(tester, {'ms': 100, 'x': 1200, 'y': 900, 'width': 576});
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'at rest');
      expect(gone, isFalse);
      for (var i = 0; i < 70; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(gone, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(_covered(tester), isFalse);
    });

    testWidgets('a phone slow to answer (the first opening after '
        'installing) still has one, and the app lets go of it', (tester) async {
      final phone = tester.binding.defaultBinaryMessenger;
      phone.setMockMethodCallHandler(channel, (call) async {
        await Future<void>.delayed(const Duration(milliseconds: 900));
        return true;
      });
      addTearDown(() => phone.setMockMethodCallHandler(channel, null));
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final asked = PhoneLaunch.ask();
      debugDefaultTargetPlatformOverride = null;
      await tester.pump(const Duration(seconds: 1));
      await asked;
      expect(PhoneLaunch.stays, isTrue);
    });

    testWidgets('one the app won\'t let go of hears so, and goes by itself: '
        'no answer at all, or told once it was let go of', (tester) async {
      Future<bool> taken() async {
        ByteData? said;
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(const MethodCall('shown')),
          (reply) => said = reply,
        );
        return said != null;
      }

      final phone = tester.binding.defaultBinaryMessenger;
      phone.setMockMethodCallHandler(channel, (call) => Future.any([]));
      addTearDown(() => phone.setMockMethodCallHandler(channel, null));
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final asked = PhoneLaunch.ask();
      debugDefaultTargetPlatformOverride = null;
      await tester.pump(const Duration(seconds: 5));
      await asked;
      expect(PhoneLaunch.stays, isFalse);
      expect(await taken(), isFalse);

      phone.setMockMethodCallHandler(channel, (call) async => null);
      PhoneLaunch.onShown((_) {});
      expect(await taken(), isTrue);
      await PhoneLaunch.letGo();
      expect(await taken(), isFalse);
    });

    testWidgets('with the login first, the phone hears it goes by itself', (
      tester,
    ) async {
      PhoneLaunch.pretend(stays: true);
      PhoneLaunch.leave();
      var answered = false;
      ByteData? said;
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(const MethodCall('shown')),
        (reply) {
          answered = true;
          said = reply;
        },
      );
      expect(answered, isTrue);
      expect(said, isNull, reason: 'nobody takes it');
      expect(PhoneLaunch.stays, isFalse);
    });

    testWidgets('opened without its picture, or with no word of it, the '
        'eclipse arrives in the app', (tester) async {
      for (final told in [true, false]) {
        phone(tester, () {});
        await tester.pumpWidget(
          MaterialApp(
            home: LaunchCover(key: UniqueKey(), child: const _Inicio()),
          ),
        );
        if (told) await shown(tester, null);
        await tester.pump(const Duration(milliseconds: 600));
        expect(LaunchCover.up, isTrue, reason: 'arriving, told: $told');
        for (var i = 0; i < 180 && LaunchCover.up; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(LaunchCover.up, isFalse);
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(seconds: 1));
        expect(_covered(tester), isFalse);
      }
    });
  });

  testWidgets('it turns into the body in sight on Inicio, and into none that '
      'waits or is under another page', (tester) async {
    const screen = Size(800, 600);
    Widget page({required bool awake, required double top}) => MaterialApp(
      home: Stack(
        children: [
          Positioned(
            left: 300,
            top: top,
            width: 200,
            height: 200,
            child: TickerMode(
              enabled: awake,
              child: const LaunchLanding(
                sun: true,
                radius: 91,
                child: SizedBox(),
              ),
            ),
          ),
        ],
      ),
    );
    await tester.pumpWidget(page(awake: true, top: 100));
    expect(LaunchLanding.seen(screen), (
      at: const Offset(400, 200),
      radius: 91.0,
      sun: true,
    ));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => const SizedBox()));
    await tester.pumpAndSettle();
    expect(LaunchLanding.seen(screen), isNull, reason: 'another page over it');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(page(awake: false, top: 100));
    expect(LaunchLanding.seen(screen), isNull, reason: 'it waits');
    await tester.pumpWidget(page(awake: true, top: -400));
    expect(LaunchLanding.seen(screen), isNull, reason: 'scrolled away');
    await tester.pumpWidget(const SizedBox());
    expect(LaunchLanding.seen(screen), isNull);
  });

  testWidgets('the body it turns into waits for it still, and goes on from '
      'there once it\'s the one seen', (tester) async {
    LaunchCover.raise();
    final moving = <bool>[];
    final body = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: LaunchCover(
          child: Center(
            child: LaunchLanding(
              sun: false,
              radius: 91,
              child: SizedBox.square(
                key: body,
                dimension: 300,
                child: Builder(
                  builder: (context) {
                    moving.add(TickerMode.valuesOf(context).enabled);
                    return const ColoredBox(color: Color(0xFFFFFFFF));
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final kept = tester.element(find.byKey(body));
    expect(moving, [true]);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(LaunchCover.up, isFalse);
    expect(moving, [true, false], reason: 'held');
    await tester.pump(const Duration(milliseconds: 1000));
    expect(_covered(tester), isTrue, reason: 'not there yet');
    expect(moving, [true, false]);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 16));
    expect(_covered(tester), isFalse);
    expect(moving, [true, false, true]);
    expect(tester.element(find.byKey(body)), same(kept));
    await tester.pump(const Duration(seconds: 1));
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

/// An image that's always still on its way.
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
