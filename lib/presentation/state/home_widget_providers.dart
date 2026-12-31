import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../data/cloud/crash_reports.dart';
import '../../domain/entities/game.dart';
import '../../domain/logic/racha.dart';
import '../../domain/sunny/movie.dart';
import '../../l10n/l10n.dart';
import '../navigation/from_outside.dart';
import '../navigation/launch_cover.dart';
import '../widgets/sky/moon_phase.dart';
import 'language_providers.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'seron_providers.dart';

/// Constelar's widget on the home screen (Android): what it shows is sent
/// from here whenever it changes, and the +1 tapped on it comes back here
/// to be taken in, dated when it was tapped.
abstract final class HomeWidget {
  static const _channel = MethodChannel('constelar/widget');

  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Listens to the widget while the app runs: its steps, and where a tap
  /// on it asks to go (also the tap that opened the app).
  static Future<void> start(ProviderContainer c) async {
    if (!_android) return;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'steps':
          await takeSteps(c);
        case 'open':
          goFromOutside(c, call.arguments as String?);
      }
    });
    try {
      goFromOutside(c, await _channel.invokeMethod<String>('route'));
      await takeSteps(c);
    } on Object {
      // An older build without the widget.
    }
  }

  /// The +1s tapped on the widget, each on the day and hour it was tapped.
  static Future<void> takeSteps(ProviderContainer c) async {
    final raw = await _channel.invokeMethod<String>('steps');
    final steps = (jsonDecode(raw ?? '[]') as List)
        .cast<Map<String, Object?>>();
    if (steps.isEmpty) return;
    await applySteps(c, steps);
    // The widget drew its own +1: drawn again from what's saved.
    _sent = null;
    c.invalidate(homeWidgetKeeperProvider);
  }

  @visibleForTesting
  static Future<void> applySteps(
    ProviderContainer c,
    List<Map<String, Object?>> steps,
  ) async {
    for (final s in steps) {
      try {
        await _applyStep(c, s);
      } on Object catch (e, stack) {
        // The widget hands its steps over once: one that fails doesn't take
        // the rest with it.
        CrashReports.report(e, stack, doing: 'taking in a widget step');
      }
    }
  }

  static Future<void> _applyStep(
    ProviderContainer c,
    Map<String, Object?> s,
  ) async {
    final id = s['id'] as String?;
    if (id == null) return;
    final at = DateTime.fromMillisecondsSinceEpoch((s['at'] as num).toInt());
    if (s['kind'] == 'ep') {
      final movies = await c.read(movieRepositoryProvider).watchAll().first;
      final m = movies.where((m) => m.id == id).firstOrNull;
      if (m == null) return;
      if (m.episodes case final all? when m.episodesSeen >= all) return;
      await c.read(movieActionsProvider).stepEpisodes(m.id, 1, at: at);
    } else {
      await c
          .read(libraryActionsProvider)
          .edit(id, (g) => g.copyWith(hours: g.hours + 1), at: at);
    }
  }

  static String? _sent;

  static Future<void> send(Map<String, Object?> data) async {
    if (!_android) return;
    final json = jsonEncode(data);
    if (json == _sent) return;
    _sent = json;
    try {
      await _channel.invokeMethod<void>('update', json);
    } on Object {
      _sent = null;
    }
  }
}

/// What the widget shows: the streak (the widget works out tonight's state
/// itself, so it turns at midnight with the app closed), the words in the
/// app's language, and what's underway, with its +1.
@visibleForTesting
Map<String, Object?> homeWidgetData({
  required Racha racha,
  required RachaKindling kindling,
  required DateTime today,
  required AppLocalizations l,
  required bool south,
  String? poster,
}) {
  String day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
  final lastLit = racha.length == 0
      ? null
      // By the calendar: the day the clocks change isn't 24 hours long.
      : day(
          racha.today
              ? today
              : DateTime(today.year, today.month, today.day - 1),
        );
  // Numbers written in by the widget: the words around them come from here.
  String template(String text, Map<String, String> marks) {
    for (final e in marks.entries) {
      text = text.replaceAll(e.key, e.value);
    }
    return text;
  }

  final Movie? series = kindling.series;
  final Game? world = kindling.world;
  return {
    'length': racha.length,
    'lastLit': lastLit,
    'south': south,
    't': {
      'lit': l.widgetLit,
      'risk': l.widgetAtRisk,
      'out': l.widgetOut,
      'day1': l.widgetDays(1),
      'dayN': l.widgetDays(2),
      'nothing': l.widgetNothing,
      'phases': [
        l.moonNew,
        l.moonWaxingCrescent,
        l.moonFirstQuarter,
        l.moonWaxingGibbous,
        l.moonFull,
        l.moonWaningGibbous,
        l.moonLastQuarter,
        l.moonWaningCrescent,
      ],
      'epOf': template(l.movieEpisodesSeen(900001, 900002), {
        '900001': '{s}',
        '900002': '{t}',
      }),
      'epOne': l.movieEpisodesSeenOpen(1),
      'epOpen': template(l.movieEpisodesSeenOpen(900001), {'900001': '{s}'}),
      // Under a thousand: a bigger one is written with its separator.
      'hours': template(formatHours(901), {'901': '{h}'}),
      'stepEp': '+1',
      'stepHour': l.rachaKindleHour,
    },
    'row': series != null
        ? {
            'kind': 'ep',
            'id': series.id,
            'title': series.title,
            'seen': series.episodesSeen,
            'total': series.episodes,
            'poster': poster,
            'route': '/pelicula/${series.id}',
          }
        : world != null
        ? {
            'kind': 'hour',
            'id': world.id,
            'title': world.title,
            'hours': world.hours,
            'poster': poster,
            'route': '/juego/${world.id}',
          }
        : null,
  };
}

/// The cover of the row [homeWidgetData] shows: a series with none has
/// none, not the world's.
@visibleForTesting
String? widgetCover(RachaKindling kindling) => kindling.series != null
    ? kindling.series!.posterUrl
    : kindling.world?.coverUrl;

/// Keeps the home-screen widget in step with the app. Watched once, above
/// every screen; quiet everywhere but Android.
final homeWidgetKeeperProvider = Provider<void>((ref) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  // Not a streak of 0 while the library is still being read.
  if (!ref.watch(seronLedgerProvider).hasValue ||
      !ref.watch(gamesProvider).hasValue ||
      !ref.watch(moviesProvider).hasValue) {
    return;
  }
  final racha = ref.watch(rachaProvider);
  final kindling = ref.watch(rachaKindlingProvider);
  final today = ref.watch(todayProvider);
  final l = lookupAppLocalizations(
    resolveLocale(
      ref.watch(appLanguageProvider),
      PlatformDispatcher.instance.locale,
    ),
  );
  final cover = widgetCover(kindling);
  var gone = false;
  ref.onDispose(() => gone = true);
  // A moment after the last change: a burst of edits sends once.
  final wait = Timer(const Duration(milliseconds: 600), () async {
    // Nor while the app opens: it can wait, Inicio can't.
    await LaunchCover.calm;
    if (gone) return;
    final poster = await _posterFile(cover);
    if (gone) return;
    await HomeWidget.send(
      homeWidgetData(
        racha: racha,
        kindling: kindling,
        today: today,
        l: l,
        south: phoneInTheSouth(),
        poster: poster,
      ),
    );
  });
  ref.onDispose(wait.cancel);
});

/// The cover kept on the phone for the widget, small: fetched once.
Future<String?> _posterFile(String? url) async {
  if (url == null) return null;
  try {
    return await keptPoster(
      url,
      Directory('${(await getApplicationSupportDirectory()).path}/widget'),
      http.get,
    );
  } on Object {
    return null;
  }
}

/// How long the widget waits for a cover: past it, it's drawn without one.
/// The streak doesn't wait for a picture on a bad connection.
@visibleForTesting
const posterWait = Duration(seconds: 8);

/// [url]'s cover in [dir], fetched with [get] if it isn't there yet.
@visibleForTesting
Future<String?> keptPoster(
  String url,
  Directory dir,
  Future<http.Response> Function(Uri) get, {
  Duration wait = posterWait,
}) async {
  try {
    final name = 'cover_${url.hashCode.toUnsigned(32).toRadixString(16)}.jpg';
    final file = File('${dir.path}/$name');
    if (await file.exists()) return file.path;
    final small = url.replaceFirst('/w342/', '/w154/');
    final res = await get(Uri.parse(small)).timeout(wait);
    if (res.statusCode != 200) return null;
    await dir.create(recursive: true);
    // Only the one shown is kept.
    await for (final old in dir.list()) {
      if (old is File) await old.delete();
    }
    // Set aside first: one cut halfway would stay as the cover for good.
    final whole = File('${file.path}.tmp');
    await whole.writeAsBytes(res.bodyBytes, flush: true);
    await whole.rename(file.path);
    return file.path;
  } on Object {
    return null;
  }
}
