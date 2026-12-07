import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/notifications/notification_service.dart';
import '../../domain/logic/avisos.dart';
import '../../domain/logic/estrenos.dart';
import '../../l10n/l10n.dart';
import 'estrenos_providers.dart';
import 'language_providers.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

/// The phone's notices: Android's on the app, none on the web or in tests.
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => LocalNotifications.instance ?? const NoNotifications(),
);

const _enabledKey = 'avisos';
const _askedKey = 'avisos_asked';

final _enabledRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_enabledKey),
);

/// Notices of releases on the phone: on unless turned off in Perfil.
final avisosEnabledProvider = Provider<bool>(
  (ref) => ref.watch(_enabledRawProvider).value != 'off',
);

/// What would be scheduled now, soonest first.
final avisosPlanProvider = Provider<List<Aviso>>((ref) {
  final games = ref.watch(gamesProvider).value;
  final movies = ref.watch(moviesProvider).value;
  if (games == null || movies == null) return const [];
  return planAvisos(
    games: games,
    movies: movies,
    cache: ref.watch(releaseCacheProvider),
    now: ref.watch(clockProvider)(),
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
    for (final a in plan) '${a.key}=${a.at.toIso8601String()}',
  ].join('|');
});

/// Keeps the phone's waiting notices in step with the library.
class AvisosScheduler {
  AvisosScheduler(this._ref);

  final Ref _ref;
  String? _done;

  Future<void> sync() async {
    final signature = _ref.read(avisosSignatureProvider);
    if (signature.isEmpty || signature == _done) return;
    final service = _ref.read(notificationServiceProvider);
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
    await service.replaceAll(
      [
        for (final a in plan)
          PhoneNotice(
            id: a.id,
            at: a.at,
            title: a.kind == EstrenoKind.game
                ? l.avisoGameTitle(a.title)
                : l.avisoEpisodeTitle(a.title),
            body: a.kind == EstrenoKind.game
                ? l.avisoGameBody
                : l.avisoEpisodeBody,
            route: a.route,
          ),
      ],
      channelName: l.avisoChannel,
      channelDescription: l.avisoChannelBody,
    );
    _done = signature;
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
