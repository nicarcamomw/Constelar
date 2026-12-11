import 'package:constelar/presentation/widgets/glass/glass.dart';
import 'package:constelar/presentation/widgets/glass/glass_controls.dart';
import 'package:constelar/presentation/widgets/glass/glass_snapshot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget app({bool root = true, bool still = false}) => MaterialApp(
    builder: (context, child) => root
        ? RepaintBoundary(key: GlassSnapshot.rootKey, child: child)
        : child!,
    home: Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () => showGlassSheet<void>(
            context,
            still: still,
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

  testWidgets('the page under a sheet is not drawn while it comes up, and is '
      'back once it is open', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('abrir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('abrir'), findsNothing);
    expect(find.text('abrir', skipOffstage: false), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('abrir'), findsOneWidget);
  });

  testWidgets('under a still sheet it waits until the sheet is gone, or the '
      'screen turns', (tester) async {
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(still: true));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('hoja'), findsOneWidget);
    expect(find.text('abrir'), findsNothing);
    await tester.drag(find.text('hoja'), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.text('hoja'), findsNothing);
    expect(find.text('abrir'), findsOneWidget);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1800, 2400);
    await tester.pumpAndSettle();
    expect(find.text('hoja'), findsOneWidget);
    expect(find.text('abrir'), findsOneWidget);
  });
}
