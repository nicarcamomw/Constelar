import 'package:constelar/presentation/widgets/pressable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('it sinks the moment the finger lands, springs back, and taps', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: Pressable(
            onTap: () => taps++,
            child: const SizedBox.square(dimension: 44, key: Key('b')),
          ),
        ),
      ),
    );
    double press() =>
        tester.state<PressableState>(find.byType(Pressable)).press;

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('b'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(press(), greaterThan(0.5), reason: 'sunk while held, at once');
    await gesture.up();
    expect(taps, 1);
    await tester.pumpAndSettle();
    expect(press(), closeTo(0, 0.001), reason: 'back to rest');

    // A finger that moves on (a scroll) lets go without the tap.
    final drag = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('b'))),
    );
    await drag.moveBy(const Offset(0, 40));
    await drag.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
  });
}
