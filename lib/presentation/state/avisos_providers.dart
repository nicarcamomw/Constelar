import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/notifications/notification_service.dart';
import '../../domain/logic/avisos.dart';
import '../../l10n/l10n.dart';
import 'estrenos_providers.dart';
import 'language_providers.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'seron_providers.dart' show rachaProvider;
import 'sky_providers.dart' show prefsRepositoryProvider;

/// The phone's notices: Android's on the app, none on the web or in tests.
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => LocalNotifications.instance ?? const NoNotifications(),
);

const _enabledKey = 'avisos';

/// A new name: under the old one ('avisos_asked') it was written down before
/// the phone could ask, so nobody ever was.
const _askedKey = 'avisos_permiso_pedido';

final _enabledRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_enabledKey),
);

/// Notices on the phone (releases, the streak): on unless turned off in Perfil.
final avisosEnabledProvider = Provider<bool>(
  (ref) => ref.watch(_enabledRawProvider).value != 'off',
);

/// What would be scheduled now, soonest first.
final avisosPlanProvider = Provider<List<Aviso>>((ref) {
  final games = ref.watch(gamesProvider).value;
  final movies = ref.watch(moviesProvider).value;
  if (games == null || movies == null) return const [];
  // Read again at midnight: what comes out today shows today.
  ref.watch(todayProvider);
  return planAvisos(
    games: games,
    movies: movies,
    cache: ref.watch(releaseCacheProvider),
    now: ref.watch(clockProvider)(),
    racha: ref.watch(rachaProvider),
  );
});

/// Changes when what's scheduled should: the plan, the switch, the language.
final avisosSignatureProvider = Provider<String>((ref) {
  if (!ref.watch(_enabledRawProvider).hasValue) return '';
  final on = ref.watch(avisosEnabledProvider);
  final lang = ref.watch(appLanguageProvider).name;
  final plan = ref.watch(avisosPlanProvider);
  return [
    on ? 'on' : 'off',
    lang,
    for (final a in plan) '${a.key}=${a.at.toIso8601String()}x${a.days}',
  ].join('|');
});

/// Keeps the phone's waiting notices in step with the library.
class AvisosScheduler {
  AvisosScheduler(this._ref);

  final Ref _ref;
  String? _done;
  Future<void> _last = Future.value();

  /// One at a time: a plan that's no longer true can't land after the one
  /// that replaced it.
  Future<void> sync() =>
      _last = _last.catchError((Object _) {}).then((_) => _sync());

  Future<void> _sync() async {
    final signature = _ref.read(avisosSignatureProvider);
    if (signature.isEmpty || signature == _done) return;
    final service = _ref.read(notificationServiceProvider);
    // Not ready yet (it starts after the first frame, and this runs again
    // then), or never: nothing to ask, and nothing asked.
    if (service is NoNotifications) return;
    final prefs = _ref.read(prefsRepositoryProvider);
    if (!_ref.read(avisosEnabledProvider)) {
      await service.cancelAll();
      _done = signature;
      return;
    }
    final plan = _ref.read(avisosPlanProvider);
    if (plan.isEmpty) {
      await service.cancelAll();
      _done = signature;
      return;
    }
    // Asked once, the first time there's something to tell; after that,
    // only the switch in Perfil asks again.
    final asked = await prefs.watch(_askedKey).first == '1';
    if (!asked) await prefs.set(_askedKey, '1');
    if (!await service.permitted(ask: !asked)) return;
    final l = _strings();
    await service.replaceAll([for (final a in plan) _worded(a, l)]);
    _done = signature;
  }

  PhoneNotice _worded(Aviso a, AppLocalizations l) {
    final (title, body) = switch (a.kind) {
      AvisoKind.game => (l.avisoGameTitle(a.title), l.avisoGameBody),
      AvisoKind.episode => (l.avisoEpisodeTitle(a.title), l.avisoEpisodeBody),
      AvisoKind.racha => (l.avisoRachaTitle(a.days), l.avisoRachaBody),
    };
    final racha = a.kind == AvisoKind.racha;
    return PhoneNotice(
      id: a.id,
      channel: racha
          ? NoticeChannel(
              id: 'racha',
              name: l.avisoRachaChannel,
              description: l.avisoRachaChannelBody,
            )
          : NoticeChannel(
              id: 'estrenos',
              name: l.avisoChannel,
              description: l.avisoChannelBody,
            ),
      at: a.at,
      title: title,
      body: body,
      route: a.route,
      // Past midnight it would no longer be true. Android may show it up to
      // an hour late (inexact, to need no alarm permission): gone by then.
      lasts: racha ? const Duration(hours: 24 - rachaNoticeHour - 1) : null,
    );
  }

  /// The switch in Perfil. Turning it on asks for the permission; false if
  /// the phone says no.
  Future<bool> setEnabled(bool on) async {
    await _ref
        .read(prefsRepositoryProvider)
        .set(_enabledKey, on ? 'on' : 'off');
    if (!on) return true;
    await _ref.read(prefsRepositoryProvider).set(_askedKey, '1');
    final ok = await _ref
        .read(notificationServiceProvider)
        .permitted(ask: true);
    _done = null;
    await sync();
    return ok;
  }

  /// The words, in the language the app speaks.
  AppLocalizations _strings() => lookupAppLocalizations(
    resolveLocale(
      _ref.read(appLanguageProvider),
      PlatformDispatcher.instance.locale,
    ),
  );
}

final avisosSchedulerProvider = Provider<AvisosScheduler>(AvisosScheduler.new);
