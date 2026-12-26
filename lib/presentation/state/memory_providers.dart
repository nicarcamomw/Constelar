import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ambiente/ambiente.dart';
import '../../domain/logic/un_dia_como_hoy.dart';
import 'library_providers.dart';
import 'movie_providers.dart' show moviesProvider;

/// What a world remembers of today's date: read again only when its
/// library changes or the day turns.
final memoriesProvider = Provider.family<List<Memory>, Ambiente>((ref, a) {
  final today = ref.watch(todayProvider);
  return switch (a) {
    Ambiente.tsuki => UnDiaComoHoy.worlds(
      ref.watch(gamesProvider).value ?? const [],
      today,
    ),
    Ambiente.sunny => UnDiaComoHoy.works(
      ref.watch(moviesProvider).value ?? const [],
      today,
    ),
  };
});
