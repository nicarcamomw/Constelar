import 'package:constelar/presentation/navigation/page_motion.dart';
import 'package:constelar/presentation/navigation/surface_page.dart';
import 'package:constelar/presentation/navigation/steady_controller.dart';
import 'package:constelar/presentation/widgets/hero_flight.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// How many times each page's own drawing was asked for.
final _drawn = <String, int>{};

class _Counted extends CustomPainter {
  _Counted(this.who, Listenable beat) : super(repaint: beat);
  final String who;
  @override
  void paint(Canvas canvas, Size size) {
    _drawn[who] = (_drawn[who] ?? 0) + 1;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.teal);
  }

  @override
  bool shouldRepaint(_Counted old) => false;
}

/// A page always moving something, with a cover on it.
class _Busy extends StatefulWidget {
  const _Busy(this.who, {required this.cover});
  final String who;
  final double cover;
  @override
  State<_Busy> createState() => _BusyState();
}

class _BusyState extends State<_Busy> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Counted(widget.who, _c),
    child: Center(
      child: Hero(
        tag: 'cover',
        flightShuttleBuilder: flyFromBelow,
        child: SizedBox.square(
          dimension: widget.cover,
          child: const ColoredBox(color: Colors.amber),
        ),
      ),
    ),
  );
}

void main() {
  SurfacePage<void> page(Widget child) => SurfacePage(
    transitionDuration: const Duration(milliseconds: 340),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    transitionsBuilder: (context, animation, _, child) =>
        SurfaceMotion(animation: animation, child: child),
    child: child,
  );

  Future<NavigatorState> open(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: PageStill(child: _Busy('list', cover: 60))),
    );
    return tester.state<NavigatorState>(find.byType(Navigator));
  }

  const frame = Duration(milliseconds: 8);

  testWidgets('while a ficha comes or goes neither page is drawn again: only '
      'the cover flies', (tester) async {
    final nav = await open(tester);
    nav.push(page(const _Busy('ficha', cover: 240)).createRoute(nav.context));
    await tester.pump();
    await tester.pump(frame);
    await tester.pump(frame);
    expect(SurfacePage.moving.value, isNotNull);
    _drawn.clear();
    for (var i = 0; i < 20; i++) {
      await tester.pump(frame);
    }
    expect(_drawn, isEmpty);
    for (var i = 0; i < 30; i++) {
      await tester.pump(frame);
    }
    // In: itself again, and moving.
    expect(SurfacePage.moving.value, isNull);
    expect(_drawn['ficha'], greaterThan(0));

    nav.pop();
    await tester.pump();
    await tester.pump(frame);
    await tester.pump(frame);
    _drawn.clear();
    for (var i = 0; i < 20; i++) {
      await tester.pump(frame);
    }
    expect(_drawn, isEmpty);
    for (var i = 0; i < 20; i++) {
      await tester.pump(frame);
    }
    expect(SurfacePage.moving.value, isNull);
    expect(_drawn['list'], greaterThan(0));
    expect(find.byType(_Busy), findsOneWidget);
  });

  testWidgets('what the page takes to be built isn\'t taken from its opening', (
    tester,
  ) async {
    final c = SteadyController(
      vsync: tester,
      duration: const Duration(milliseconds: 340),
      reverseDuration: const Duration(milliseconds: 260),
    );
    addTearDown(c.dispose);
    c.forward();
    await tester.pump();
    // A long first frame: counted as one.
    await tester.pump(const Duration(milliseconds: 90));
    expect(c.value, closeTo(1 / 60 / 0.34, 0.001));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(c.value, closeTo((1 / 60 + 0.16) / 0.34, 0.001));
    await tester.pump(const Duration(milliseconds: 200));
    expect(c.status, AnimationStatus.completed);
    c.reverse();
    await tester.pump();
    // Turned back halfway, from where it was.
    await tester.pump(const Duration(milliseconds: 130));
    expect(c.status, AnimationStatus.reverse);
    expect(c.value, greaterThan(0.9));
    c.forward();
    expect(c.value, greaterThan(0.9));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(c.value, 1);
  });

  testWidgets('with the phone\'s animations off, it\'s drawn as it is', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final nav = await open(tester);
    nav.push(page(const _Busy('ficha', cover: 240)).createRoute(nav.context));
    await tester.pump();
    await tester.pump(frame);
    expect(SurfacePage.moving.value, isNull);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(_Busy), findsOneWidget);
  });

  testWidgets('a title on a flying cover keeps the style of its list', (
    tester,
  ) async {
    Widget cover(double size) => Material(
      child: Center(
        child: Hero(
          tag: 'cover',
          flightShuttleBuilder: flyFromBelow,
          child: SizedBox.square(dimension: size, child: const Text('Aurora')),
        ),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: cover(60)));
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    void plain() {
      final flying = find.descendant(
        of: find.byType(FittedBox),
        matching: find.byType(RichText),
      );
      final text = tester.widget<RichText>(flying).text;
      expect(text.style?.decoration, isNot(TextDecoration.underline));
    }

    nav.push(page(cover(240)).createRoute(nav.context));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    plain();
    await tester.pumpAndSettle();
    nav.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    plain();
    await tester.pumpAndSettle();
  });
}
