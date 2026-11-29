import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/seron_providers.dart';
import 'package:constelar/presentation/state/sky_providers.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// Everything the app keeps on the device, in memory, for widget tests.
class MemoryStore {
  MemoryStore({
    MemoryGameRepository? games,
    MemorySeronRepository? seron,
    MemoryTrophyRepository? trophies,
    MemoryPrefsRepository? prefs,
  })  : games = games ?? MemoryGameRepository(),
        seron = seron ?? MemorySeronRepository(),
        trophies = trophies ?? MemoryTrophyRepository(),
        prefs = prefs ?? MemoryPrefsRepository();

  final MemoryGameRepository games;
  final MemorySeronRepository seron;
  final MemoryTrophyRepository trophies;
  final MemoryPrefsRepository prefs;

  List<Override> get overrides => [
        gameRepositoryProvider.overrideWithValue(games),
        seronRepositoryProvider.overrideWithValue(seron),
        trophyRepositoryProvider.overrideWithValue(trophies),
        prefsRepositoryProvider.overrideWithValue(prefs),
      ];
}
