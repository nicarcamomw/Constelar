import 'package:constelar/presentation/widgets/hero_flight.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A cover in the list, as the libraries draw theirs.
Widget _cover(String id) => SizedBox(
  width: 60,
  height: 90,
  child: LandingGlow(
    tag: 'poster:$id',
    color: const Color(0xFFFFAA00),
    round: 0.08,
    child: Hero(
      tag: 'poster:$id',
      flightShuttleBuilder: flyFromBelow,
      child: const ColoredBox(color: Color(0xFF223344)),
    ),
  ),
);

Widget _flying(String id, double width) => Hero(
  tag: 'poster:$id',
  flightShuttleBuilder: flyFromBelow,
  child: SizedBox(width: width, height: width * 1.5),
);

void main() {
  /// Opens a ficha of a over the list of a and b, whose row recommends b,
  /// and closes it: which of the list's covers shine as it lands.
  Future<Set<String>> landed(
    WidgetTester tester, {
    required bool settled,
  }) async {
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        home: Scaffold(
          body: Center(child: Row(children: [_cover('a'), _cover('b')])),
        ),
      ),
    );
    final row = _flying('b', 40);
    var flewIn = 0;
    nav.currentState!.push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => Scaffold(
          body: Column(
            children: [
              _flying('a', 120),
              settled ? SettledFlights(child: row) : row,
            ],
          ),
        ),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    flewIn = find.byType(FittedBox).evaluate().length;
    await tester.pumpAndSettle();
    nav.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    final shining = {
      for (final id in ['a', 'b'])
        if (tester
                .widget<CustomPaint>(
                  find
                      .descendant(
                        of: find.byWidgetPredicate(
                          (w) => w is LandingGlow && w.tag == 'poster:$id',
                        ),
                        matching: find.byType(CustomPaint),
                      )
                      .first,
                )
                .painter !=
            null)
          id,
      if (flewIn > 1) 'flew in: $flewIn',
    };
    await tester.pumpAndSettle();
    return shining;
  }

  testWidgets('back from a ficha, only the cover opened shines in the list: '
      'not the ones its row recommends', (tester) async {
    expect(await landed(tester, settled: true), {'a'});
  });

  testWidgets('without it, a recommended cover flies out of the list and '
      'back, shining', (tester) async {
    expect(await landed(tester, settled: false), {'a', 'b', 'flew in: 2'});
  });
}
