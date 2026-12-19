import 'package:constelar/l10n/app_localizations.dart';
import 'package:constelar/presentation/widgets/library/priority_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('dragging a row by its handle keeps the new order', (
    tester,
  ) async {
    List<String>? saved;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('es'),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showPrioritySheet<String>(
                  context,
                  items: const ['a', 'b', 'c'],
                  idOf: (s) => s,
                  rowOf: (s) => PriorityRow(
                    title: 'Mundo $s',
                    picture: const SizedBox(height: 56),
                  ),
                  accent: Colors.blue,
                  onOrder: (ids) => saved = ids,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Ordena por prioridad'), findsOneWidget);

    // The last one, up to the top.
    final handle = find.byIcon(Icons.drag_handle_rounded).last;
    final first = tester.getCenter(find.text('Mundo a'));
    final g = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(
        Offset(0, (first.dy - tester.getCenter(handle).dy - 30) / 10),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(saved, ['c', 'a', 'b']);
  });
}
