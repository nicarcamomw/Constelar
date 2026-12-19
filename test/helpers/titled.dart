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
