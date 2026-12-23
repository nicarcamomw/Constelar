import 'package:constelar/presentation/widgets/settled_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

class _Counter extends StatefulWidget {
  const _Counter();
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  static int made = 0;
  @override
  void initState() {
    super.initState();
    made++;
  }

  @override
  Widget build(BuildContext context) => const SizedBox(width: 20, height: 20);
}

void main() {
  testWidgets('a layer of its own only while partly seen, state kept', (
    tester,
  ) async {
    final c = AnimationController(
      vsync: const TestVSync(),
      duration: const Duration(milliseconds: 100),
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      Center(
        child: SettledFade(opacity: c, child: const _Counter()),
      ),
    );
    RenderSettledFade fade() =>
        tester.renderObject<RenderSettledFade>(find.byType(SettledFade));
    expect(fade().isRepaintBoundary, isFalse);
    expect(fade().paintsChild(fade().child!), isFalse);
    c.value = 0.5;
    await tester.pump();
    expect(fade().isRepaintBoundary, isTrue);
    expect(fade().debugLayer, isA<OpacityLayer>());
    expect((fade().debugLayer! as OpacityLayer).alpha, 128);
    c.value = 1;
    await tester.pump();
    expect(fade().isRepaintBoundary, isFalse);
    expect(fade().paintsChild(fade().child!), isTrue);
    c.value = 0.3;
    await tester.pump();
    expect(fade().isRepaintBoundary, isTrue);
    expect(_CounterState.made, 1);
  });
}
