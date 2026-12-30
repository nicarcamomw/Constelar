import 'package:constelar/presentation/screens/search/search_screen.dart';
import 'package:constelar/presentation/screens/sunny/movies/movie_grid.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// [title] written out, or a poster in Buscar that bears it (a poster has
/// no name under it: the poster says it).
Finder titled(String title, {bool skipOffstage = true}) =>
    find.byWidgetPredicate(
      (w) => switch (w) {
        Text(:final data) => data == title,
        MovieTile(:final result) => result.title == title,
        ResultTile(:final result) => result.name == title,
        _ => false,
      },
      description: 'titled "$title"',
      skipOffstage: skipOffstage,
    );

/// The button that closes Buscar's filters, whatever it says is waiting.
final showButton = find
    .byWidgetPredicate(
      (w) =>
          w is Text &&
          (w.data == 'Listo' ||
              w.data == 'Sin resultados' ||
              RegExp(r'^Ver .*resultados?$').hasMatch(w.data ?? '')),
      description: 'the button out of the filters',
    )
    .last;

/// With nothing asked, Buscar's list is under its doors: down to it.
Future<void> toSearchList(WidgetTester tester) async {
  await tester.ensureVisible(
    find.byElementPredicate(
      (e) => switch (e.widget) {
        // Not the other world's, which waits built.
        Text(data: 'ESTA SEMANA' || 'BRILLANDO ESTE AÑO') =>
          TickerMode.getValuesNotifier(e).value.enabled,
        _ => false,
      },
      skipOffstage: false,
    ),
  );
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
