import 'package:constelar/presentation/widgets/hero_flight.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget cover(Key key) => LandingGlow(
    key: key,
    tag: 'poster:1',
    color: Colors.orange,
    round: 0.1,
    child: Hero(
      tag: 'poster:1',
      flightShuttleBuilder: flyFromBelow,
      child: const SizedBox.square(
        dimension: 60,
        child: ColoredBox(color: Colors.blue),
      ),
    ),
  );

  testWidgets('the same title in two rows: the one touched flies', (
    tester,
  ) async {
    final nav = GlobalKey<NavigatorState>();
    const upper = Key('upper'), lower = Key('lower');
    var both = true;
    late StateSetter change;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        home: StatefulBuilder(
          builder: (context, set) {
            change = set;
            return Column(
              children: [
                if (both) cover(upper),
                const SizedBox(height: 300),
                cover(lower),
              ],
            );
          },
        ),
      ),
    );
    bool flies(Key key) => tester
        .widget<HeroMode>(
          find.descendant(of: find.byKey(key), matching: find.byType(HeroMode)),
        )
        .enabled;
    expect((flies(upper), flies(lower)), (true, false));

    await tester.tap(find.byKey(lower));
    nav.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => Align(
          alignment: Alignment.bottomRight,
          // As a ficha's own cover: a hero alone.
          child: Hero(
            tag: 'poster:1',
            flightShuttleBuilder: flyFromBelow,
            child: const SizedBox.square(dimension: 90),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
    // On its way from the lower one, not from the top of the screen.
    expect(tester.getTopLeft(find.byType(FittedBox)).dy, greaterThan(300));
    await tester.pumpAndSettle();
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    expect((flies(upper), flies(lower)), (false, true));

    // The upper one touched, then gone: the lower one can fly again.
    await tester.tap(find.byKey(upper));
    await tester.pump();
    expect((flies(upper), flies(lower)), (true, false));
    change(() => both = false);
    await tester.pump();
    await tester.pump();
    expect(flies(lower), isTrue);
  });
}
