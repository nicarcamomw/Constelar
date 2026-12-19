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
                for (final name in ['Jugando', 'Pendientes'])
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
    expect(find.text('Jugando 0'), findsOneWidget);
    final before = tester.getTopLeft(find.text('Pendientes')).dy;

    await tester.tap(find.text('Jugando'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    // Halfway: what follows is on its way up.
    final halfway = tester.getTopLeft(find.text('Pendientes')).dy;
    expect(halfway, lessThan(before));
    await tester.pumpAndSettle();
    expect(find.text('Jugando 0'), findsNothing);
    expect(tester.getTopLeft(find.text('Pendientes')).dy, lessThan(halfway));
    expect(find.text('Pendientes 0'), findsOneWidget);

    await tester.tap(find.text('Jugando'));
    await tester.pumpAndSettle();
    expect(find.text('Jugando 0'), findsOneWidget);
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
}
