import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/game_search_service.dart';
import '../../domain/entities/steam_game.dart';
import '../../domain/logic/steam_match.dart';
import 'library_providers.dart';
import 'search_providers.dart' show gameSearchServiceProvider, noRetry;
import 'sky_providers.dart' show prefsRepositoryProvider;

const _userKey = 'steam_user';

/// Whether Steam can be asked: this build has a backend, and it has
/// Steam's key. Until it's known, no; with no connection, it's asked again
/// the next time the card is in sight.
final steamReadyProvider = FutureProvider.autoDispose<bool>((ref) async {
  final service = ref.watch(gameSearchServiceProvider);
  if (service is! SteamSource) return false;
  final ready = await (service as SteamSource).steamReady();
  if (ref.mounted) ref.keepAlive();
  return ready;
}, retry: noRetry);

/// The profile asked for last time, to update from it.
final steamUserProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_userKey),
);

enum SteamPhase {
  idle,

  /// Asking Steam.
  reading,

  /// The library is here: which worlds come is the Controller's to say.
  found,
  saving,
  done,

  /// Nothing came: [SteamImportState.trouble] says why, or it was the
  /// connection.
  failed,
}

class SteamImportState {
  const SteamImportState({
    this.phase = SteamPhase.idle,
    this.trouble,
    this.games = const [],
    this.played = 0,
    this.fresh = 0,
    this.better = 0,
    this.added = 0,
    this.updated = 0,
    this.missing = const [],
  });

  final SteamPhase phase;
  final SteamTrouble? trouble;

  /// What Steam holds.
  final List<SteamGame> games;

  /// Not in the library yet: the ones played, and all.
  final int played, fresh;

  /// Already in the library, with more to tell.
  final int better;

  /// Once done: how many came, and how many were completed.
  final int added, updated;

  /// Played, and unknown to IGDB.
  final List<String> missing;
}

/// Brings a Steam library into Tsuki's: read once, shown in numbers, and
/// saved when the Controller says which. It lives with the app, not with a
/// screen: leaving the card doesn't stop it.
class SteamImport extends Notifier<SteamImportState> {
  var _run = 0;

  @override
  SteamImportState build() => const SteamImportState();

  void reset() {
    _run++;
    state = const SteamImportState();
  }

  Future<void> read(String typed) async {
    final user = typed.trim();
    final service = ref.read(gameSearchServiceProvider);
    if (user.isEmpty || service is! SteamSource) return;
    final run = ++_run;
    state = const SteamImportState(phase: SteamPhase.reading);
    try {
      final shelf = await (service as SteamSource).steam(user);
      if (run != _run) return;
      if (shelf.trouble case final trouble?) {
        state = SteamImportState(phase: SteamPhase.failed, trouble: trouble);
        return;
      }
      await ref.read(prefsRepositoryProvider).set(_userKey, user);
      final library = SteamMatch(
        await ref.read(gameRepositoryProvider).watchAll().first,
      );
      if (run != _run) return;
      var played = 0, fresh = 0, better = 0;
      for (final g in shelf.games) {
        if (g.result == null) continue;
        final here = library.of(g);
        if (here == null) {
          fresh++;
          if (g.played) played++;
        } else if (SteamMatch.improves(here, g)) {
          better++;
        }
      }
      state = SteamImportState(
        phase: SteamPhase.found,
        games: shelf.games,
        played: played,
        fresh: fresh,
        better: better,
        missing: [
          for (final g in shelf.games)
            if (g.result == null && g.played) g.name,
        ],
      );
    } on Object {
      if (run == _run) state = const SteamImportState(phase: SteamPhase.failed);
    }
  }

  /// Saves what was found: [all], or only what was played. What's already
  /// in the library is completed either way.
  Future<void> bring({required bool all}) async {
    final found = state;
    if (found.phase != SteamPhase.found) return;
    state = const SteamImportState(phase: SteamPhase.saving);
    try {
      final library = SteamMatch(
        await ref.read(gameRepositoryProvider).watchAll().first,
      );
      final out = await ref.read(libraryActionsProvider).bring([
        for (final g in found.games)
          if (all || g.played || library.of(g) != null) g,
      ]);
      state = SteamImportState(
        phase: SteamPhase.done,
        added: out.added,
        updated: out.updated,
        missing: found.missing,
      );
    } on Object {
      state = const SteamImportState(phase: SteamPhase.failed);
    }
  }
}

final steamImportProvider = NotifierProvider<SteamImport, SteamImportState>(
  SteamImport.new,
);
