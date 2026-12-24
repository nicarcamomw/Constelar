import 'package:constelar/l10n/app_localizations.dart';
import 'package:constelar/presentation/widgets/search/refine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<List<String>> pump(WidgetTester tester) async {
    final removed = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) => RefineBar(
                active: [
                  for (final name in ['Comedia', 'Terror'])
                    if (!removed.contains(name))
                      ActiveFilter(
                        label: name,
                        icon: Icons.star,
                        onRemove: () => setState(() => removed.add(name)),
                      ),
                ],
                onOpen: () {},
                onClear: () {},
                hint: '',
                accent: Colors.amber,
                withButton: false,
              ),
            ),
          ),
        ),
      ),
    );
    return removed;
  }

  testWidgets('pulled out of the bar, it comes apart and goes', (tester) async {
    final removed = await pump(tester);
    final g = await tester.startGesture(tester.getCenter(find.text('Comedia')));
    for (var i = 0; i < 8; i++) {
      await g.moveBy(const Offset(4, 14));
      await tester.pump(const Duration(milliseconds: 16));
    }
    // It follows the finger, both ways.
    final at = tester.getCenter(find.text('Comedia'));
    expect(at.dy, greaterThan(tester.getCenter(find.text('Terror')).dy + 60));
    await g.up();
    await tester.pump(const Duration(milliseconds: 200));
    expect(removed, isEmpty, reason: 'still turning to dust');
    await tester.pumpAndSettle();
    expect(removed, ['Comedia']);
    expect(find.text('Comedia'), findsNothing);
  });

  testWidgets('let go short, it springs back and stays', (tester) async {
    final removed = await pump(tester);
    final home = tester.getCenter(find.text('Comedia'));
    final g = await tester.startGesture(home);
    for (var i = 0; i < 3; i++) {
      await g.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(removed, isEmpty);
    expect(tester.getCenter(find.text('Comedia')), home);
  });

  testWidgets('a tap takes it off too', (tester) async {
    final removed = await pump(tester);
    await tester.tap(find.text('Terror'));
    await tester.pumpAndSettle();
    expect(removed, ['Terror']);
  });

  testWidgets('two taken off at once are both off', (tester) async {
    // As the real bar: each pill's own closure holds the filters it was
    // built with, less its own.
    var on = {'Comedia', 'Terror'};
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              final now = on;
              return RefineBar(
                active: [
                  for (final name in now)
                    ActiveFilter(
                      label: name,
                      icon: Icons.star,
                      onRemove: () =>
                          setState(() => on = {...now}..remove(name)),
                    ),
                ],
                onOpen: () {},
                onClear: () {},
                hint: '',
                accent: Colors.amber,
                withButton: false,
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Terror'));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('Comedia'));
    await tester.pumpAndSettle();
    expect(on, isEmpty);
  });
}
