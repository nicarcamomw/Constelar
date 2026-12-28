import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../core/theme/tokens.dart';
import '../../data/notifications/notification_service.dart';
import '../../domain/logic/avisos.dart';
import '../../domain/logic/llegadas.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/sunny/movie_filters.dart';
import '../../domain/sunny/movie_result.dart';
import '../../l10n/l10n.dart';
import 'avisos_providers.dart';
import 'language_providers.dart';
import 'library_providers.dart' show clockProvider;
import 'movie_providers.dart';
import 'my_streamers_providers.dart';
import 'read_awake.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

const _seenKey = 'llegadas_vistas';
const _atKey = 'llegadas_revisadas';

/// The services looked for the last time.
const _servicesKey = 'llegadas_servicios';

/// Tells when a title kept to see comes to one of the Controller's
/// streaming services ("Llegó a Netflix"): Sunny's orange, a tap opens it.
///
/// Looked at as the app opens or comes back to the front, at most every
/// [every], for the most recent titles kept to see; the answer of where
/// each streams is the one Sunny's fichas use. Nothing without services
/// chosen, with notices off, or on a phone without them.
class LlegadasWatcher {
  LlegadasWatcher(this._ref) {
    // Kept listened, so their values are there when it looks: a provider
    // nobody listens to stays paused, with its first value.
    for (final p in <ProviderListenable<Object?>>[
      myStreamersProvider,
      avisosEnabledProvider,
      appLanguageProvider,
    ]) {
      _ref.listen(p, (_, _) {});
    }
  }

  final Ref _ref;
  Future<void>? _running;

  /// How often it looks: where things stream changes about once a day.
  static const every = Duration(hours: 12);

  /// How many titles it looks at (the most recently kept first).
  static const most = 80;

  /// More arrivals than this at once come as one notice.
  static const apart = 3;

  /// One look at a time.
  Future<void> check() => _running ??= _check().whenComplete(() {
    _running = null;
  });

  Future<void> _check() async {
    final service = _ref.read(notificationServiceProvider);
    if (service is NoNotifications) return;
    if (!_ref.read(avisosEnabledProvider)) return;
    final mine = _ref.read(myStreamersProvider);
    if (mine.isEmpty) return;
    final prefs = _ref.read(prefsRepositoryProvider);
    final now = _ref.read(clockProvider)();
    final last = DateTime.tryParse(await prefs.watch(_atKey).first ?? '');
    // One from the future (the phone's clock was ahead) doesn't count: it
    // would look at nothing until that day came.
    if (last != null && !last.isAfter(now) && now.difference(last) < every) {
      return;
    }
    final List<Movie> movies;
    try {
      movies = await _ref
          .readAwake(moviesProvider.future)
          .timeout(const Duration(seconds: 30));
    } on Object {
      return;
    }
    final kept = [
      for (final m in movies)
        if (m.status == MovieStatus.porVer && m.ref != null) m,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final looked = kept.take(most).toList();
    final before = _decode(await prefs.watch(_seenKey).first);
    final raw = await prefs.watch(_servicesKey).first;
    final services = raw == null ? null : _names(raw);
    // What was known of a title says nothing of a service chosen since.
    final sameServices =
        services != null && mine.every((s) => services.contains(s.name));
    final tmdb = _ref.read(movieSearchServiceProvider);
    final where = <String, List<String>>{};
    var answered = 0;
    await Future.wait([
      for (final m in looked)
        tmdb
            .streaming(m.ref!)
            .timeout(const Duration(seconds: 20))
            .then(
              (list) {
                answered++;
                where[m.id] = _mine(list, mine);
              },
              // Not reachable now: what was known of it stays, or with a new
              // service it's taken note of anew the next time.
              onError: (Object _) {
                if (!sameServices) return;
                if (before?[m.id] case final was?) where[m.id] = was;
              },
            ),
    ]);
    // Nothing answered (no internet): looked at again next time.
    if (answered == 0 && looked.isNotEmpty) return;
    final (:seen, :arrived) = compareLlegadas(
      before: before,
      now: where,
      services: services,
    );
    await prefs.set(_servicesKey, jsonEncode([for (final s in mine) s.name]));
    await prefs.set(_seenKey, jsonEncode(seen));
    await prefs.set(_atKey, now.toIso8601String());
    if (arrived.isEmpty || !await service.permitted()) return;
    final l = _strings();
    final byId = {for (final m in looked) m.id: m};
    if (arrived.length > apart) {
      await service.showNow(
        _notice(
          key: 'llegadas:${now.toIso8601String()}',
          title: l.llegadasManyTitle(arrived.length),
          body: l.llegadasManyBody,
          route: '/biblioteca',
          at: now,
          l: l,
        ),
      );
      return;
    }
    for (final a in arrived) {
      final m = byId[a.id];
      if (m == null) continue;
      await service.showNow(
        _notice(
          key: 'llegada:${a.id}:${a.service}',
          title: l.llegadaTitle(a.service),
          body: l.llegadaBody(m.title),
          route: '/pelicula/${Uri.encodeComponent(m.id)}',
          at: now,
          l: l,
        ),
      );
    }
  }

  /// Of where a title streams, the Controller's services, by their names
  /// as the Controller chose them.
  static List<String> _mine(List<WatchProvider> list, List<Streamer> mine) => [
    for (final s in mine)
      if (list.any((p) => sameService(p.name, s.name))) s.name,
  ];

  static Set<String>? _names(String raw) {
    try {
      return {for (final s in jsonDecode(raw) as List) s as String};
    } on Object {
      return null;
    }
  }

  static Map<String, List<String>>? _decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(raw) as Map<String, dynamic>).entries)
          key: [for (final s in value as List) s as String],
      };
    } on Object {
      return null;
    }
  }

  PhoneNotice _notice({
    required String key,
    required String title,
    required String body,
    required String route,
    required DateTime at,
    required AppLocalizations l,
  }) => PhoneNotice(
    id: Aviso.idOf(key),
    channel: NoticeChannel(
      id: 'llegadas',
      name: l.llegadaChannel,
      description: l.llegadaChannelBody,
    ),
    at: at,
    title: title,
    body: body,
    route: route,
    color: SunnyColors.solDeep,
  );

  AppLocalizations _strings() => lookupAppLocalizations(
    resolveLocale(
      _ref.read(appLanguageProvider),
      PlatformDispatcher.instance.locale,
    ),
  );
}

final llegadasWatcherProvider = Provider<LlegadasWatcher>(LlegadasWatcher.new);
