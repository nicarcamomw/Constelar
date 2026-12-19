import 'package:constelar/presentation/widgets/arrive.dart';
import 'package:constelar/presentation/widgets/library/spine_shelf.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('spines fill each row flush but the last, thicker as they hold '
      'more', () {
    final rows = SpineShelf.rows(List.filled(25, 0.5), 372);
    expect(rows.length, greaterThan(1));
    for (final row in rows.take(rows.length - 1)) {
      final used =
          row.fold(0.0, (a, e) => a + e.$2) + SpineShelf.gap * (row.length - 1);
      expect(used, closeTo(372, 0.01));
    }
    final last = rows.last;
    expect(
      last.fold(0.0, (a, e) => a + e.$2) + SpineShelf.gap * (last.length - 1),
      lessThanOrEqualTo(372),
    );
    expect([for (final r in rows) ...r].length, 25);
    final thin = SpineShelf.rows([0, 1], 372).single;
    expect(thin[0].$2, SpineShelf.minWidth);
    expect(thin[1].$2, SpineShelf.maxWidth);
  });

  testWidgets('a touch lifts a spine and opens it under its row; again, '
      'it closes', (tester) async {
    final names = [for (var i = 0; i < 30; i++) 'Mundo $i'];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              SpineShelf<String>(
                items: names,
                idOf: (n) => n,
                arrival: ArrivalWindow(),
                bottom: 0,
                accent: Colors.blue,
                spineOf: (n) => Spine(
                  title: n,
                  picture: (_) => const SizedBox(),
                  color: Colors.blue,
                  icon: Icons.star,
                  semantics: n,
                ),
                panelOf: (context, n, close) =>
                    TextButton(onPressed: close, child: Text('Panel de $n')),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Panel de'), findsNothing);

    await tester.tap(find.byType(SpineFace).at(2));
    await tester.pumpAndSettle();
    expect(find.text('Panel de Mundo 2'), findsOneWidget);

    // Another of the same row: the panel tells it instead.
    await tester.tap(find.byType(SpineFace).at(0));
    await tester.pumpAndSettle();
    expect(find.text('Panel de Mundo 0'), findsOneWidget);
    expect(find.text('Panel de Mundo 2'), findsNothing);

    await tester.tap(find.byType(SpineFace).at(0));
    await tester.pumpAndSettle();
    expect(find.textContaining('Panel de'), findsNothing);

    await tester.tap(find.byType(SpineFace).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Panel de Mundo 1'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Panel de'), findsNothing);
  });
}
