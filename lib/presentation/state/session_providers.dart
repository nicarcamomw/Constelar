import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/logic/world_session.dart';
import '../../domain/repositories/prefs_repository.dart';
import 'library_providers.dart';
import 'sky_providers.dart';

const _sessionKey = 'world_session';

final _sessionRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_sessionKey),
);

/// The world lit right now, if one is: kept in the prefs, so it stays lit
/// with the app closed.
final worldSessionProvider = Provider<WorldSession?>(
  (ref) => parseSession(ref.watch(_sessionRawProvider).value),
);

/// Lighting a world and putting it out.
class SessionActions {
  SessionActions(this._prefs, this._library, this._clock);

  final PrefsRepository _prefs;
  final LibraryActions _library;
  final DateTime Function() _clock;

  /// Lights [gameId] from now.
  Future<void> start(String gameId) =>
      _prefs.set(_sessionKey, encodeSession((gameId: gameId, since: _clock())));

  /// How long [session] has been lit.
  Duration litFor(WorldSession session) => _clock().difference(session.since);

  /// Puts [session] out; its time goes to the world's hours unless [add]
  /// is false. The hours added.
  Future<double> end(WorldSession session, {bool add = true}) async {
    final hours = add ? sessionHours(litFor(session)) : 0.0;
    await _prefs.set(_sessionKey, '');
    if (hours > 0) {
      await _library.edit(
        session.gameId,
        (g) => g.copyWith(hours: ((g.hours + hours) * 10).round() / 10),
      );
    }
    return hours;
  }
}

final sessionActionsProvider = Provider<SessionActions>(
  (ref) => SessionActions(
    ref.watch(prefsRepositoryProvider),
    ref.watch(libraryActionsProvider),
    ref.watch(clockProvider),
  ),
);
