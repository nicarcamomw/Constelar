import 'package:constelar/data/repositories/boveda_repositories.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/data/repositories/travesia_repositories.dart';
import 'package:constelar/data/cloud/cloud_mirror.dart';
import 'package:constelar/presentation/state/boveda_providers.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/movie_providers.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/state/sky_providers.dart';
import 'package:constelar/presentation/state/travesia_providers.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// Everything the app keeps on the device, in memory, for widget tests.
class MemoryStore {
  MemoryStore({
    MemoryGameRepository? games,
    MemorySeronRepository? seron,
    MemoryTrophyRepository? trophies,
    MemoryPrefsRepository? prefs,
    MemoryTravesiaRepository? travesias,
    MemoryMovieRepository? movies,
  }) : movies = movies ?? MemoryMovieRepository(),
       travesias = travesias ?? MemoryTravesiaRepository(),
       games = games ?? MemoryGameRepository(),
       seron = seron ?? MemorySeronRepository(),
       trophies = trophies ?? MemoryTrophyRepository(),
       // The first steps seen already: an empty library here isn't someone
       // new, and they'd come over whatever is being tested.
       prefs = prefs ?? MemoryPrefsRepository({'first_steps_seen': 'yes'});

  final MemoryGameRepository games;
  final MemorySeronRepository seron;
  final MemoryTrophyRepository trophies;
  final MemoryPrefsRepository prefs;
  final MemoryTravesiaRepository travesias;
  final MemoryMovieRepository movies;
  final bovedas = MemoryBovedaRepository();
  final mirror = MemoryCloudMirror();

  List<Override> get overrides => [
    gameRepositoryProvider.overrideWithValue(games),
    seronRepositoryProvider.overrideWithValue(seron),
    trophyRepositoryProvider.overrideWithValue(trophies),
    prefsRepositoryProvider.overrideWithValue(prefs),
    travesiaRepositoryProvider.overrideWithValue(travesias),
    bovedaRepositoryProvider.overrideWithValue(bovedas),
    movieRepositoryProvider.overrideWithValue(movies),
    cloudMirrorProvider.overrideWithValue(mirror),
  ];
}
