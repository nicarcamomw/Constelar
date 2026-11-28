import 'package:constelar/presentation/widgets/glass/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('GlassCard paints its child and answers taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GlassCard(onTap: () => taps++, child: const Text('Seron')),
      ),
    ));
    expect(find.text('Seron'), findsOneWidget);
    await tester.tap(find.text('Seron'));
    expect(taps, 1);
  });
}
