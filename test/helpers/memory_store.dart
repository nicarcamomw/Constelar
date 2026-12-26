import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/widgets.dart' show FontWeight;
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

/// Those who come with the first things seen in Sunny, already met: for a
/// test about something else that sees one, so no reveal is over it.
Future<void> meetTheFirstOfSunny(MemoryStore store) async {
  final at = DateTime(2026);
  for (final id in ['akane', 'ares_x']) {
    await store.trophies.earn(id, at);
    await store.trophies.markSeen(id, at);
  }
}

/// The app's letters, in before the first frame as main.dart does: one that
/// comes in between a text being measured and painted breaks the frame.
Future<void> loadLetters() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  for (final w in const [
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
  ]) {
    GoogleFonts.inter(fontWeight: w);
  }
  GoogleFonts.shipporiMincho();
  await GoogleFonts.pendingFonts();
}
