import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../data/notifications/notification_service.dart';
import '../../domain/logic/avisos.dart';
import '../../domain/logic/world_session.dart';
import '../../domain/repositories/prefs_repository.dart';
import '../../l10n/l10n.dart';
import 'avisos_providers.dart' show notificationServiceProvider;
import 'language_providers.dart';
import 'library_providers.dart';
import 'read_awake.dart';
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
      await _library.logSession(session.gameId, hours, _clock());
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

/// The notice's button that puts the lit world out.
const sessionEndAction = 'apagar:mundo';

/// The phone's notice of the world lit: there, its clock counting, while
/// one is; gone the moment it's put out (here or from its button).
class SessionNotice {
  SessionNotice(this._ref) {
    _ref.listen(
      worldSessionProvider,
      (_, session) => _show(session),
      fireImmediately: true,
    );
  }

  final Ref _ref;
  static final _id = Aviso.idOf('encendido');

  Future<void> _show(WorldSession? session) async {
    final phone = _ref.read(notificationServiceProvider);
    if (session == null) return phone.cancel(_id);
    // Opened cold, the library may still be on its way.
    final games = await _ref
        .readAwake(gamesProvider.future)
        .timeout(const Duration(seconds: 30), onTimeout: () => const []);
    // Put out (or another lit) meanwhile: that one shows instead.
    if (_ref.read(worldSessionProvider) != session) return;
    final title = games.where((g) => g.id == session.gameId).firstOrNull?.title;
    if (title == null) return phone.cancel(_id);
    final l = lookupAppLocalizations(
      resolveLocale(
        _ref.read(appLanguageProvider),
        PlatformDispatcher.instance.locale,
      ),
    );
    await phone.showOngoing(
      PhoneNotice(
        id: _id,
        channel: NoticeChannel(
          id: 'encendido',
          name: l.sessionChannel,
          description: l.sessionChannelBody,
        ),
        at: session.since,
        title: title,
        body: l.sessionNoticeBody,
        route: '/juego/${session.gameId}',
        color: AppColors.seron,
        actions: [NoticeAction(sessionEndAction, l.sessionEnd)],
      ),
      since: session.since,
    );
  }

  /// A notice's button: puts the lit world out, its time to its hours.
  /// True if it was this one's.
  Future<bool> act(String action) async {
    if (action != sessionEndAction) return false;
    final raw = await _ref
        .readAwake(_sessionRawProvider.future)
        .timeout(const Duration(seconds: 30), onTimeout: () => null);
    if (parseSession(raw) case final session?) {
      await _ref.read(sessionActionsProvider).end(session);
    }
    return true;
  }
}

final sessionNoticeProvider = Provider<SessionNotice>(SessionNotice.new);
