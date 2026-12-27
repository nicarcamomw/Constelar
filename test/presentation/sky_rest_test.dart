import 'package:constelar/presentation/widgets/sky/sky_camera.dart';
import 'package:constelar/presentation/widgets/sky/sky_clock.dart';
import 'package:constelar/presentation/widgets/sky/sunny_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A bit of sky: its clock, attached where it's drawn.
class _Sky extends StatefulWidget {
  const _Sky({required this.onClock});
  final void Function(SkyClock) onClock;

  @override
  State<_Sky> createState() => _SkyState();
}

class _SkyState extends State<_Sky> with SingleTickerProviderStateMixin {
  late final SkyClock clock = SkyClock(this);

  @override
  void initState() {
    super.initState();
    widget.onClock(clock);
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    clock.attach(context);
    return const SizedBox.expand();
  }
}

void main() {
  Future<void> run(WidgetTester tester, Duration d) async {
    for (var i = 0; i < d.inMilliseconds ~/ 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets(
    'a sky inside a tab rests under a sheet; the sheet\'s own sky goes on',
    (tester) async {
      late SkyClock page, inSheet;
      final tabKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [SkyRouteObserver()],
          // A tab: a navigator of its own inside the main one.
          home: Navigator(
            key: tabKey,
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => _Sky(onClock: (c) => page = c),
            ),
          ),
        ),
      );
      await run(tester, const Duration(milliseconds: 500));
      final before = page.t;
      expect(before, greaterThan(0.2), reason: 'the sky moves');

      showModalBottomSheet<void>(
        context: tabKey.currentContext!,
        useRootNavigator: true,
        builder: (_) =>
            SizedBox(height: 200, child: _Sky(onClock: (c) => inSheet = c)),
      );
      await tester.pumpAndSettle();
      final covered = page.t;
      final sheetStart = inSheet.t;
      await run(tester, const Duration(seconds: 1));
      expect(page.t, covered, reason: 'under the sheet it holds still');
      expect(inSheet.t, greaterThan(sheetStart + 0.5));

      Navigator.of(tabKey.currentContext!, rootNavigator: true).pop();
      await tester.pumpAndSettle();
      final back = page.t;
      await run(tester, const Duration(milliseconds: 500));
      expect(page.t, greaterThan(back + 0.2), reason: 'and wakes after');
    },
  );

  testWidgets('it rests too under a page that lets it through', (tester) async {
    late SkyClock page;
    final tabKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [SkyRouteObserver()],
        home: Navigator(
          key: tabKey,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => _Sky(onClock: (c) => page = c),
          ),
        ),
      ),
    );
    await run(tester, const Duration(milliseconds: 500));
    // A trophy's reveal, a picture full screen: a page, but see-through.
    Navigator.of(tabKey.currentContext!, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (_, _, _) => const ColoredBox(color: Color(0xF7000000)),
      ),
    );
    await tester.pumpAndSettle();
    final covered = page.t;
    await run(tester, const Duration(seconds: 1));
    expect(page.t, covered);

    Navigator.of(tabKey.currentContext!, rootNavigator: true).pop();
    await tester.pumpAndSettle();
    final back = page.t;
    await run(tester, const Duration(milliseconds: 500));
    expect(page.t, greaterThan(back + 0.2), reason: 'and wakes after');
  });

  testWidgets('under a page it rests from its coming in until it has left', (
    tester,
  ) async {
    late SkyClock under, over;
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: key,
        navigatorObservers: [SkyRouteObserver()],
        home: _Sky(onClock: (c) => under = c),
      ),
    );
    await run(tester, const Duration(milliseconds: 500));
    expect(under.t, greaterThan(0.2));
    key.currentState!.push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 400),
        reverseTransitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => _Sky(onClock: (c) => over = c),
      ),
    );
    await tester.pump();
    final covered = under.t;
    await run(tester, const Duration(milliseconds: 300));
    expect(under.t, covered, reason: 'still on its way in');
    expect(over.t, greaterThan(0.1), reason: 'the one on top moves');
    await run(tester, const Duration(milliseconds: 500));

    key.currentState!.pop();
    await run(tester, const Duration(milliseconds: 300));
    expect(under.t, covered, reason: 'still on its way out');
    await run(tester, const Duration(milliseconds: 800));
    expect(under.t, greaterThan(covered + 0.3), reason: 'and wakes after');
  });

  testWidgets('two Sunny skies of nearly one height share their rays', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(400, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // A page's sky over the tabs', a little taller: both drawn while the
    // page comes in.
    await tester.pumpWidget(
      const MaterialApp(
        home: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              width: 400,
              height: 860,
              child: SunnySky(),
            ),
            Positioned(
              left: 0,
              top: 0,
              width: 400,
              height: 800,
              child: SunnySky(seed: 31),
            ),
          ],
        ),
      ),
    );
    await run(tester, const Duration(milliseconds: 300));
    final painted = debugSunnyRaysPainted;
    expect(painted, greaterThan(0));
    await run(tester, const Duration(seconds: 1));
    expect(debugSunnyRaysPainted, painted, reason: 'kept, not painted again');
  });

  test('what stands in a sky zoomed out needs only the pixels it shows', () {
    expect(SkyDetail.of(1.2), 1);
    expect(SkyDetail.of(0.51), 1);
    expect(SkyDetail.of(0.5), 0.5);
    expect(SkyDetail.of(0.3), 0.5);
    expect(SkyDetail.of(0.12), 0.25);
  });
}
