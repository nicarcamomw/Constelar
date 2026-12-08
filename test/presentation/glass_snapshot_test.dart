import 'package:constelar/presentation/widgets/glass/glass.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:constelar/presentation/widgets/glass/glass_snapshot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget app({bool root = true}) => MaterialApp(
    builder: (context, child) => root
        ? RepaintBoundary(key: GlassSnapshot.rootKey, child: child)
        : child!,
    home: Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () => showGlassSheet<void>(
            context,
            builder: (_) => const SizedBox(height: 200, child: Text('hoja')),
          ),
          child: const Text('abrir'),
        ),
      ),
    ),
  );

  testWidgets('a glass sheet floats over one blurred photograph', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('hoja'), findsOneWidget);
    expect(find.byType(SnapshotGlass), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);

    // Dragged down and let go, it closes, and the photograph goes with it.
    await tester.drag(find.text('hoja'), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.text('hoja'), findsNothing);
    expect(find.byType(SnapshotGlass), findsNothing);
  });

  testWidgets('with nothing to photograph, the glass blurs live', (
    tester,
  ) async {
    await tester.pumpWidget(app(root: false));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassPanel), findsOneWidget);
    expect(find.byType(SnapshotGlass), findsNothing);
    expect(find.byType(BackdropFilter), findsOneWidget);
  });
}
