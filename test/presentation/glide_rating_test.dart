import 'package:constelar/domain/logic/rating.dart';
import 'package:constelar/presentation/widgets/glide_rating.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<List<double?>> pumpRating(WidgetTester tester, {double? value}) async {
    final got = <double?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) => GlideRating(
                value: value,
                onChanged: (r) => setState(() {
                  got.add(r);
                  value = r;
                }),
                lit: Icons.wb_sunny_rounded,
                off: Icons.wb_sunny_outlined,
                color: Colors.amber,
                label: (r) => '${Rating.format(r)}/5',
              ),
            ),
          ),
        ),
      ),
    );
    return got;
  }

  testWidgets('holding and sliding across the suns sets the note on release', (
    tester,
  ) async {
    final got = await pumpRating(tester);
    final row = tester.getRect(find.byType(GlideRating));
    final gesture = await tester.startGesture(
      row.centerLeft + const Offset(16, 0),
    );
    await tester.pump(const Duration(milliseconds: 600));
    for (var x = 16.0; x < row.width - 8; x += 12) {
      await gesture.moveTo(row.centerLeft + Offset(x, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 600));
    // Lit while the finger is still down, but nothing kept yet.
    expect(got, isEmpty);
    expect(find.byIcon(Icons.wb_sunny_rounded), findsNWidgets(5));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(got, [5]);

    // Sliding back to the right half of the second one keeps 2; to its
    // left half, 1.5.
    await tester.dragFrom(
      row.centerRight - const Offset(4, 0),
      Offset(-(row.width - 4 - 56), 0),
    );
    await tester.pumpAndSettle();
    expect(got.last, 2);
    await tester.dragFrom(
      row.centerRight - const Offset(4, 0),
      Offset(-(row.width - 4 - 40), 0),
    );
    await tester.pumpAndSettle();
    expect(got.last, 1.5);
  });

  testWidgets('a tap on the left half of a sun gives its half', (tester) async {
    final got = await pumpRating(tester);
    final row = tester.getRect(find.byType(GlideRating));
    // The third sun: 64..96 (26 wide, 6 apart), its left half before 80.
    await tester.tapAt(row.centerLeft + const Offset(72, 0));
    await tester.pumpAndSettle();
    expect(got, [2.5]);
    await tester.tapAt(row.centerLeft + const Offset(88, 0));
    await tester.pumpAndSettle();
    expect(got, [2.5, 3]);
  });

  testWidgets('a tap sets the note, and tapping it again clears it', (
    tester,
  ) async {
    final got = await pumpRating(tester);
    await tester.tap(find.bySemanticsLabel('3/5'));
    await tester.pumpAndSettle();
    expect(got, [3]);
    await tester.tap(find.bySemanticsLabel('3/5'));
    await tester.pumpAndSettle();
    expect(got, [3, null]);
  });
}
