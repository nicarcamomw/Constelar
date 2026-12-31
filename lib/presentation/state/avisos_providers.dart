import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';
import '../../data/notifications/notification_service.dart';
import '../../domain/ambiente/ambiente.dart';
import '../../domain/entities/game.dart';
import '../../domain/logic/avisos.dart';
import '../../domain/logic/racha.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/travesias/travesia.dart';
import '../../l10n/l10n.dart';
import '../navigation/launch_cover.dart';
import '../widgets/racha/ember_picture.dart';
import 'estrenos_providers.dart';
import 'language_providers.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'read_awake.dart';
import 'seron_providers.dart'
    show progressDaysProvider, rachaProvider, seronLedgerProvider;
import 'sky_providers.dart' show prefsRepositoryProvider;
import 'travesia_providers.dart'
    show liveTravesiasProvider, travesiaProgressProvider;
import 'week_providers.dart';

/// The phone's notices: Android's on the app, none on the web or in tests.
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => LocalNotifications.instance ?? const NoNotifications(),
);

/// The notice of the world lit right now: there while one is, whether or
/// not the rest are on.
final litNoticeId = Aviso.idOf('encendido');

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

/// When the day usually lights (see [Racha.usualMinute]): the streak calls
/// an hour after. Looked at again each day.
final rachaUsualMinuteProvider = Provider<int?>((ref) {
  final ledger = ref.watch(seronLedgerProvider).value;
  final games = ref.watch(gamesProvider).value;
  if (ledger == null || games == null) return null;
  return Racha.usualMinute(
    ledger,
    games,
    ref.watch(todayProvider),
    days: ref.watch(progressDaysProvider),
  );
});

/// A notice's button that lights the day in one step: an hour more in a
/// world, or the next episode of a series. Opened with the app.
const kindleHourAction = 'encender:hora:';
const kindleEpisodeAction = 'encender:episodio:';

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
    usualMinute: ref.watch(rachaUsualMinuteProvider),
    travesias: [
      for (final a in Ambiente.values)
        if (ref.watch(liveTravesiasProvider(a)) case (
          :final season,
          :final week,
          :final month,
        ))
          for (final t in [...season, ...week, ...month])
            if (!t.isDone)
              (
                travesia: t,
                progress: ref.watch(travesiaProgressProvider(t.id)),
              ),
    ],
  );
});

/// When Tu semana's notice comes, if it does: this Sunday at 18:00, once
/// it's turned on and the week has lit something; not once that hour is
/// past (next Monday looks at the next Sunday).
final weekNoticeAtProvider = Provider<DateTime?>((ref) {
  if (!ref.watch(weekNoticeProvider)) return null;
  final weeks = ref.watch(weekReviewProvider);
  if (weeks == null || (weeks.now.tsuki.isEmpty && weeks.now.sunny.isEmpty)) {
    return null;
  }
  final s = weeks.now.start;
  final at = DateTime(s.year, s.month, s.day + 6, 18);
  return ref.watch(clockProvider)().isBefore(at) ? at : null;
});

/// Changes when what's scheduled should: the plan, the switch, the language.
final avisosSignatureProvider = Provider<String>((ref) {
  if (!ref.watch(_enabledRawProvider).hasValue) return '';
  final on = ref.watch(avisosEnabledProvider);
  final lang = ref.watch(appLanguageProvider).name;
  final plan = ref.watch(avisosPlanProvider);
  final week = ref.watch(weekNoticeAtProvider);
  return [
    on ? 'on' : 'off',
    lang,
    'semana:${week?.toIso8601String() ?? '-'}',
    for (final a in plan) a.signature,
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
  ///
  /// Not while the app opens: every notice is written down by the phone on
  /// the thread that's getting Inicio ready.
  Future<void> sync() => _last = _last
      .catchError((Object _) {})
      .then((_) => LaunchCover.calm)
      .then((_) async {
        if (_ref.mounted) await _sync();
      });

  Future<void> _sync() async {
    final signature = _ref.read(avisosSignatureProvider);
    if (signature.isEmpty || signature == _done) return;
    final service = _ref.read(notificationServiceProvider);
    // Not ready yet (it starts after the first frame, and this runs again
    // then), or never: nothing to ask, and nothing asked.
    if (service is NoNotifications) return;
    final prefs = _ref.read(prefsRepositoryProvider);
    if (!_ref.read(avisosEnabledProvider)) {
      // The world lit isn't news: it's what's going on, and where it's put
      // out from.
      await service.cancelAll(except: {litNoticeId});
      _done = signature;
      return;
    }
    final plan = _ref.read(avisosPlanProvider);
    final week = _ref.read(weekNoticeAtProvider);
    // The day lit: the streak's call, even one already shown, is no longer
    // true.
    final withdraw = _ref.read(rachaProvider).today
        ? {
            for (final k in rachaKeysOn(rachaDay(_ref.read(todayProvider))))
              Aviso.idOf(k),
          }
        : const <int>{};
    if (plan.isEmpty && week == null) {
      await service.replaceAll(const [], withdraw: withdraw);
      _done = signature;
      return;
    }
    // Asked once, the first time there's something to tell; after that,
    // only the switch in Perfil asks again.
    final asked = await prefs.watch(_askedKey).first == '1';
    if (!asked) await prefs.set(_askedKey, '1');
    if (!await service.permitted(ask: !asked)) return;
    final l = _strings();
    await service.replaceAll([
      for (final a in plan) await _worded(a, l),
      if (week != null) _weekNotice(week, l),
    ], withdraw: withdraw);
    _done = signature;
  }

  /// Tu semana is ready: Sunday afternoon, opening Inicio, where its card
  /// waits. Gone by midnight, with the card.
  PhoneNotice _weekNotice(DateTime at, AppLocalizations l) => PhoneNotice(
    id: Aviso.idOf('semana'),
    channel: NoticeChannel(
      id: 'semana',
      name: l.weekChannel,
      description: l.weekChannelBody,
    ),
    at: at,
    title: l.weekNotice,
    body: l.weekNoticeText,
    route: '/inicio',
    lasts: DateTime(at.year, at.month, at.day + 1).difference(at),
  );

  Future<PhoneNotice> _worded(Aviso a, AppLocalizations l) async {
    if (a.racha case final call?) return _rachaNotice(a, call, l);
    if (a.travesia case final t?) return _travesiaNotice(a, t, l);
    final (title, body) = switch (a.kind) {
      AvisoKind.game => (l.avisoGameTitle(a.title), l.avisoGameBody),
      _ => (l.avisoEpisodeTitle(a.title), l.avisoEpisodeBody),
    };
    return PhoneNotice(
      id: a.id,
      channel: NoticeChannel(
        id: 'estrenos',
        name: l.avisoChannel,
        description: l.avisoChannelBody,
      ),
      at: a.at,
      title: title,
      body: body,
      route: a.route,
      // Each notice with the mark of the ambiente it comes from: a world's
      // launch with Tsuki's moon, an episode with Sunny's sun.
      mark: a.kind == AvisoKind.game ? NoticeMark.tsuki : NoticeMark.sunny,
    );
  }

  /// A Travesía's last day, with its world's mark: what it asks and how far
  /// it has come. Gone by midnight, with it.
  PhoneNotice _travesiaNotice(Aviso a, Travesia t, AppLocalizations l) =>
      PhoneNotice(
        id: a.id,
        channel: NoticeChannel(
          id: 'travesias',
          name: l.travesiasTitle,
          description: l.avisoTravesiaChannelBody,
        ),
        at: a.at,
        title: l.avisoTravesiaTitle(l.travesiaTitle(t)),
        body: l.avisoTravesiaBody(
          a.progress,
          t.target,
          l.travesiaDescription(t),
        ),
        route: a.route,
        lasts: t.end.difference(a.at),
        expanded: true,
        mark: t.isSunny ? NoticeMark.sunny : NoticeMark.tsuki,
      );

  /// The streak's call: what it's worth (the best there's been, a
  /// milestone a day away), what lights the day, and the buttons that do
  /// it without looking for it.
  Future<PhoneNotice> _rachaNotice(
    Aviso a,
    RachaCall call,
    AppLocalizations l,
  ) async {
    final title = switch (call) {
      RachaCall(last: true) => l.avisoRachaLastTitle(a.days),
      RachaCall(milestone: final m?) => l.avisoRachaMilestoneTitle(m),
      RachaCall(best: true) => l.avisoRachaBestTitle(a.days),
      _ => l.avisoRachaTitle(a.days),
    };
    final body = switch ((call.worldTitle, call.seriesTitle)) {
      (final w?, final s?) => l.avisoRachaBodyBoth(w, s),
      (final w?, null) => l.avisoRachaBodyWorld(w),
      (null, final s?) => l.avisoRachaBodySeries(s),
      _ => l.avisoRachaBody,
    };
    // Past midnight it would no longer be true. Android may show it late
    // (inexact, to need no alarm permission): gone before midnight if on
    // time, and soon after if not.
    final midnight = DateTime(a.at.year, a.at.month, a.at.day + 1);
    final left = midnight.difference(a.at);
    // Kept alight by one ambiente only, with its mark and the ember; else,
    // both, and their picture.
    final mark = switch ((call.worldId, call.seriesId)) {
      (_?, null) => NoticeMark.tsuki,
      (null, _?) => NoticeMark.sunny,
      _ => NoticeMark.both,
    };
    // Drawn only for a real phone's shade: nothing else shows it.
    Uint8List? picture;
    if (mark != NoticeMark.both &&
        _ref.read(notificationServiceProvider) is LocalNotifications) {
      try {
        picture = await EmberPicture.of(a.days, last: call.last);
      } on Object {
        // Without its picture it still calls.
      }
    }
    return PhoneNotice(
      id: a.id,
      channel: NoticeChannel(
        id: 'racha',
        name: l.avisoRachaChannel,
        description: l.avisoRachaChannelBody,
      ),
      at: a.at,
      title: title,
      body: body,
      route: a.route,
      lasts: left > const Duration(hours: 2)
          ? left - const Duration(hours: 1)
          : left - const Duration(minutes: 10),
      expanded: true,
      picture: picture,
      mark: mark,
      // The last call of the night, in its warning pink.
      color: call.last ? SunnyColors.alba : null,
      actions: [
        if (call.worldId case final id?)
          NoticeAction('$kindleHourAction$id', l.avisoRachaActionHour),
        if (call.seriesId case final id?)
          NoticeAction('$kindleEpisodeAction$id', l.avisoRachaActionEpisode),
      ],
    );
  }

  final _kindled = <String>{};

  /// A notice's button: an hour more in the world (or the next episode of
  /// the series) that lights the day, done as the app opens on Inicio,
  /// where the ember catches fire. Only while the day is still dark: a
  /// button tapped late, or twice, adds nothing. True if it lit.
  Future<bool> kindle(String action) async {
    final hour = action.startsWith(kindleHourAction);
    if (!hour && !action.startsWith(kindleEpisodeAction)) return false;
    final id = action.substring(
      (hour ? kindleHourAction : kindleEpisodeAction).length,
    );
    String? mark;
    try {
      // Opened from the notice, the library may still be on its way.
      const wait = Duration(seconds: 30);
      final games = await _ref.readAwake(gamesProvider.future).timeout(wait);
      final movies = await _ref.readAwake(moviesProvider.future).timeout(wait);
      await _ref.readAwake(seronLedgerProvider.future).timeout(wait);
      if (_ref.read(rachaProvider).today) return false;
      final day = _ref.read(todayProvider);
      // Taken before the step, so a second delivery of the same tap waits
      // out; given back if nothing lit.
      if (!_kindled.add('${day.year}-${day.month}-${day.day}')) return false;
      mark = '${day.year}-${day.month}-${day.day}';
      final lit = await _kindleStep(hour, id, games, movies);
      if (!lit) _kindled.remove(mark);
      return lit;
    } on Object {
      if (mark != null) _kindled.remove(mark);
      return false;
    }
  }

  Future<bool> _kindleStep(
    bool hour,
    String id,
    List<Game> games,
    List<Movie> movies,
  ) async {
    if (hour) {
      if (!games.any((g) => g.id == id)) return false;
      await _ref
          .read(libraryActionsProvider)
          .edit(id, (g) => g.copyWith(hours: g.hours + 1));
      return true;
    }
    for (final m in movies) {
      if (m.id != id) continue;
      if (m.episodes case final all? when m.episodesSeen >= all) {
        return false;
      }
      await _ref.read(movieActionsProvider).stepEpisodes(m.id, 1);
      return true;
    }
    return false;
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
