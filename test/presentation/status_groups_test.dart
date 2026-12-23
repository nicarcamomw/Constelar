import 'package:constelar/presentation/state/library_view_providers.dart';
import 'package:constelar/presentation/widgets/library/status_groups.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../helpers/memory_store.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('a status folds away to its title, and opens again', (
    tester,
  ) async {
    var folded = <String>{};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => CustomScrollView(
              slivers: [
                for (final name in ['En curso', 'Pendientes'])
                  StatusGroup(
                    key: ValueKey(name),
                    title: name,
                    count: 3,
                    icon: Icons.star,
                    color: Colors.blue,
                    folded: folded.contains(name),
                    onToggle: () => setState(
                      () => folded = folded.contains(name)
                          ? ({...folded}..remove(name))
                          : {...folded, name},
                    ),
                    pinnedColor: Colors.black,
                    body: () => SliverList.list(
                      children: [
                        for (var i = 0; i < 3; i++)
                          SizedBox(height: 60, child: Text('$name $i')),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('En curso 0'), findsOneWidget);
    final before = tester.getTopLeft(find.text('Pendientes')).dy;

    await tester.tap(find.text('En curso'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    // Halfway: what follows is on its way up.
    final halfway = tester.getTopLeft(find.text('Pendientes')).dy;
    expect(halfway, lessThan(before));
    await tester.pumpAndSettle();
    expect(find.text('En curso 0'), findsNothing);
    expect(tester.getTopLeft(find.text('Pendientes')).dy, lessThan(halfway));
    expect(find.text('Pendientes 0'), findsOneWidget);

    await tester.tap(find.text('En curso'));
    await tester.pumpAndSettle();
    expect(find.text('En curso 0'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Pendientes')).dy, before);
  });

  testWidgets('two quick folds both count, and are kept', (tester) async {
    final store = MemoryStore();
    late WidgetRef ref;
    await tester.pumpWidget(
      ProviderScope(
        overrides: store.overrides,
        child: Consumer(
          builder: (context, r, _) {
            ref = r;
            r.watch(tsukiFoldedProvider);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pump();
    ref.read(tsukiFoldedProvider.notifier).toggle('pendiente');
    ref.read(tsukiFoldedProvider.notifier).toggle('terminado');
    expect(ref.read(tsukiFoldedProvider), {'pendiente', 'terminado'});
    await tester.pump();
    expect(foldedFrom(await store.prefs.watch('tsuki_library_folded').first), {
      'pendiente',
      'terminado',
    });
  });

  testWidgets('folding moves what it holds without building it again, and '
      'a scroll does not build its title again', (tester) async {
    var folded = false;
    var bodies = 0;
    var cells = 0;
    late StateSetter set;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              set = setState;
              return CustomScrollView(
                slivers: [
                  StatusGroup(
                    title: 'En curso',
                    count: 30,
                    icon: Icons.star,
                    color: Colors.blue,
                    folded: folded,
                    onToggle: () {},
                    pinnedColor: Colors.black,
                    body: () {
                      bodies++;
                      return SliverList.builder(
                        itemCount: 30,
                        itemBuilder: (_, i) {
                          cells++;
                          return SizedBox(height: 60, child: Text('$i'));
                        },
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    final b0 = bodies, c0 = cells;
    set(() => folded = true);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    await tester.pumpAndSettle();
    expect(bodies - b0, lessThanOrEqualTo(1));
    // Built once as it starts folding, never on each of its frames.
    expect(cells - c0, lessThanOrEqualTo(c0));
    set(() => folded = false);
    await tester.pumpAndSettle();
    final titles = find.text('En curso');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -80));
    await tester.pump();
    final before = tester.element(titles).widget;
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -40));
    await tester.pump();
    // Still pinned: the very same title, not built again.
    expect(identical(tester.element(titles).widget, before), isTrue);
  });
}
