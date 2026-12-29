import 'package:constelar/presentation/widgets/sliver_swap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StateSetter set;
  var id = 'a';
  var rows = 40;
  var word = 'uno';
  final scroll = ScrollController();

  Future<void> open(WidgetTester tester, {bool still = false}) async {
    id = 'a';
    rows = 40;
    word = 'uno';
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: StatefulBuilder(
            builder: (context, setState) {
              set = setState;
              return CustomScrollView(
                controller: scroll,
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: 400)),
                  SliverSwap(
                    id: id,
                    sliver: SliverList.builder(
                      itemCount: rows,
                      itemBuilder: (_, i) =>
                          SizedBox(height: 50, child: Text('$id $word $i')),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  double seen(WidgetTester tester) => tester
      .widget<SliverFadeTransition>(find.byType(SliverFadeTransition))
      .opacity
      .value;

  testWidgets('what was there fades, then what comes: the first time too', (
    tester,
  ) async {
    await open(tester);
    expect(seen(tester), 1);
    set(() => id = 'b');
    await tester.pump();
    // Still what was there.
    expect(find.text('a uno 0'), findsOneWidget);
    expect(find.text('b uno 0'), findsNothing);
    await tester.pump(const Duration(milliseconds: 60));
    expect(seen(tester), inExclusiveRange(SliverSwap.faintest, 1));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump();
    expect(find.text('b uno 0'), findsOneWidget);
    expect(find.text('a uno 0'), findsNothing);
    expect(seen(tester), lessThan(1));
    await tester.pumpAndSettle();
    expect(seen(tester), 1);
  });

  testWidgets('the same one is kept up to date with no fade', (tester) async {
    await open(tester);
    set(() => word = 'dos');
    await tester.pump();
    expect(find.text('a dos 0'), findsOneWidget);
    expect(seen(tester), 1);
  });

  testWidgets('picked and picked back before it went: it stays; two picked in '
      'a row: the last one', (tester) async {
    await open(tester);
    set(() => id = 'b');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    set(() => id = 'a');
    await tester.pumpAndSettle();
    expect(find.text('a uno 0'), findsOneWidget);
    expect(seen(tester), 1);

    set(() => id = 'b');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    set(() => id = 'c');
    await tester.pumpAndSettle();
    expect(find.text('c uno 0'), findsOneWidget);
    expect(find.text('b uno 0'), findsNothing);
    expect(seen(tester), 1);
  });

  testWidgets('a shorter one keeps the page where it is, and the room left '
      'goes as it is scrolled away', (tester) async {
    await open(tester);
    scroll.jumpTo(350);
    await tester.pump();
    set(() {
      id = 'b';
      rows = 2;
    });
    await tester.pumpAndSettle();
    expect(scroll.offset, 350);
    expect(find.text('b uno 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Back up: nothing under it to scroll to any more.
    scroll.jumpTo(0);
    await tester.pump();
    expect(scroll.position.maxScrollExtent, 0);
  });

  testWidgets('without motion it is there at once', (tester) async {
    await open(tester, still: true);
    set(() => id = 'b');
    await tester.pump();
    expect(find.text('b uno 0'), findsOneWidget);
    expect(seen(tester), 1);
  });
}
