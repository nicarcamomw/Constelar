import 'package:constelar/presentation/state/live_watch.dart';
import 'package:constelar/presentation/widgets/search/refine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _Count extends Notifier<int> {
  @override
  int build() => 0;
  void up() => state++;
}

final _count = NotifierProvider<_Count, int>(_Count.new);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> host(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(child: SizedBox(width: 320, child: child)),
      ),
    ),
  );

  testWidgets('the kind picked is the widest, its whole name out; the others '
      'share the rest', (tester) async {
    const names = ['Todo', 'Películas', 'Series', 'Personas'];
    var picked = 0;
    late StateSetter set;
    await host(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          set = setState;
          return KindSwitch<int>(
            items: [
              for (final (i, n) in names.indexed) KindItem(i, n, Icons.star),
            ],
            value: picked,
            onChanged: (v) => setState(() => picked = v),
            accent: Colors.amber,
          );
        },
      ),
    );
    final bar = tester.getRect(find.byType(KindSwitch<int>));
    for (var i = 0; i < names.length; i++) {
      set(() => picked = i);
      await tester.pumpAndSettle();
      final name = tester.getRect(find.text(names[i]).hitTestable());
      expect(name.left, greaterThan(bar.left));
      expect(name.right, lessThan(bar.right));
      final icons = [
        for (var k = 0; k < names.length; k++)
          tester.getCenter(find.byIcon(Icons.star).at(k)).dx,
      ];
      expect([...icons]..sort(), icons, reason: 'in their order');
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the filters square folds away and comes back, never at once', (
    tester,
  ) async {
    var show = true;
    late StateSetter set;
    await host(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          set = setState;
          return Row(
            children: [
              const Expanded(child: SizedBox(key: Key('field'), height: 48)),
              FoldingSquare(
                show: show,
                child: const SizedBox.square(dimension: 48),
              ),
            ],
          );
        },
      ),
    );
    double field() => tester.getSize(find.byKey(const Key('field'))).width;
    final full = field();
    set(() => show = false);
    await tester.pump();
    expect(field(), closeTo(full, 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(field(), allOf(greaterThan(full), lessThan(320)));
    await tester.pumpAndSettle();
    expect(field(), 320);
    set(() => show = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(field(), allOf(greaterThan(full), lessThan(320)));
    await tester.pumpAndSettle();
    expect(field(), full);
  });

  testWidgets('a row of filters unfolds as it comes and folds as it goes', (
    tester,
  ) async {
    var on = false;
    late StateSetter set;
    await host(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          set = setState;
          return UnfoldingRow(child: on ? const SizedBox(height: 40) : null);
        },
      ),
    );
    double height() => tester.getSize(find.byType(UnfoldingRow)).height;
    expect(height(), 0);
    set(() => on = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(height(), allOf(greaterThan(0), lessThan(40)));
    await tester.pumpAndSettle();
    expect(height(), 40);
    set(() => on = false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(height(), allOf(greaterThan(0), lessThan(40)));
    await tester.pumpAndSettle();
    expect(height(), 0);
  });

  testWidgets('a tab behind takes a change in before it is gone to', (
    tester,
  ) async {
    var shown = false;
    var built = 0;
    late StateSetter set;
    // The same one all along: only what it watches rebuilds it.
    final screen = Consumer(
      builder: (context, ref, _) {
        built++;
        return Text(
          '${ref.watchLive(_count)}',
          textDirection: TextDirection.ltr,
        );
      },
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return TickerMode(enabled: shown, child: screen);
          },
        ),
      ),
    );
    built = 0;
    container.read(_count.notifier).up();
    await tester.pump();
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    final before = built;
    set(() => shown = true);
    await tester.pump();
    expect(built, before, reason: 'nothing left for the tap');
    container.read(_count.notifier).up();
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
  });
}
