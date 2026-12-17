import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/backup/respaldo.dart';
import 'boveda_providers.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'seron_providers.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

/// The library to a file and back.
final respaldoProvider = Provider<Respaldo>(
  (ref) => Respaldo(
    games: ref.watch(gameRepositoryProvider),
    seron: ref.watch(seronRepositoryProvider),
    trophies: ref.watch(trophyRepositoryProvider),
    prefs: ref.watch(prefsRepositoryProvider),
    bovedas: ref.watch(bovedaRepositoryProvider),
    movies: ref.watch(movieRepositoryProvider),
    now: ref.watch(clockProvider),
  ),
);
