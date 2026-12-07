import 'package:constelar/presentation/widgets/loading_block.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('every skeleton fits a narrow phone without overflowing', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                DetailSkeleton(),
                CoverRowSkeleton(count: 6),
                RowSkeleton(),
                TextSkeleton(lines: 1),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.byType(LoadingBlock), findsWidgets);
    expect(find.byType(Text), findsNothing, reason: 'shapes, no letters');
  });
}
