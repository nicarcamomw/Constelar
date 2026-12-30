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

  testWidgets('answering the finger redraws the one pressed, not what is '
      'around it; at rest it has no layer of its own', (tester) async {
    var beside = 0, inside = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: Column(
            children: [
              CustomPaint(
                painter: _Count(() => beside++),
                size: const Size(200, 60),
              ),
              Pressable(
                onTap: () {},
                child: CustomPaint(
                  painter: _Count(() => inside++),
                  size: const Size(200, 60),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final sink = tester
        .renderObjectList(
          find.descendant(
            of: find.byType(Pressable),
            matching: find.byWidgetPredicate(
              (w) => '${w.runtimeType}' == '_Sink',
            ),
          ),
        )
        .single;
    expect(sink.isRepaintBoundary, isFalse);
    beside = inside = 0;
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(Pressable)),
    );
    for (var i = 0; i < 20; i++) {
      if (i == 4) await finger.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(sink.isRepaintBoundary, isTrue);
    expect(inside, greaterThan(15));
    expect(beside, lessThanOrEqualTo(1), reason: 'only as it sets apart');
    await finger.up();
    await tester.pumpAndSettle();
    expect(sink.isRepaintBoundary, isFalse);
    expect(beside, lessThanOrEqualTo(2), reason: 'and as it comes back');
    // And again, as many times as it's pressed.
    await tester.tap(find.byType(Pressable));
    await tester.pumpAndSettle();
    expect(sink.isRepaintBoundary, isFalse);
    expect(tester.takeException(), isNull);
  });
}

class _Count extends CustomPainter {
  _Count(this.painted);
  final VoidCallback painted;

  @override
  void paint(Canvas canvas, Size size) => painted();

  @override
  bool shouldRepaint(_Count old) => false;
}
