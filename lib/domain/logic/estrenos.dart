import 'dart:convert';

import '../entities/game.dart';
import '../sunny/movie.dart';
import 'release_day.dart';

/// What the stores last said of one awaited title: a game's launch day, or
/// a series' latest episode out and the day of the next.
class ReleaseInfo {
  const ReleaseInfo({
    this.date,
    this.said,
    this.season,
    this.episode,
    this.next,
    this.askedAt,
  });

  /// A game: the day it first comes out. A series: its latest episode's.
  final DateTime? date;

  /// A game: how well the store says [date] is known, if it did.
  final DatePrecision? said;

  /// A game: how well its launch is known.
  DatePrecision get gameDay => gamePrecision(date, said);

  /// A series: the latest episode's number.
  final int? season;
  final int? episode;

  /// A series: the day the next episode airs, if announced.
  final DateTime? next;

  /// When the stores were last asked about it (null: not since this is
  /// kept): the longest without asking goes first.
  final DateTime? askedAt;

  ReleaseInfo asked(DateTime at) => ReleaseInfo(
    date: date,
    said: said,
    season: season,
    episode: episode,
    next: next,
    askedAt: at,
  );

  Map<String, Object?> toJson() => {
    if (date != null) 'd': _ymd(date!),
    if (said != null) 'p': said!.name,
    if (season != null) 's': season,
    if (episode != null) 'e': episode,
    if (next != null) 'n': _ymd(next!),
    if (askedAt != null) 'q': askedAt!.millisecondsSinceEpoch,
  };

  factory ReleaseInfo.fromJson(Map<String, dynamic> j) => ReleaseInfo(
    date: DateTime.tryParse(j['d'] as String? ?? ''),
    said: DatePrecision.byName(j['p']),
    season: j['s'] as int?,
    episode: j['e'] as int?,
    next: DateTime.tryParse(j['n'] as String? ?? ''),
    askedAt: switch (j['q']) {
      final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
      _ => null,
    },
  );
}

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Release days kept on this phone (not synced: any phone can ask again).
/// Keys: `g:<game id>` for games, the movie id (`tv:<id>`) for series.
class ReleaseCache {
  const ReleaseCache({this.items = const {}, this.checkedAt});

  final Map<String, ReleaseInfo> items;

  /// When the stores were last asked.
  final DateTime? checkedAt;

  static String gameKey(Game g) => 'g:${g.id}';

  ReleaseInfo? forGame(Game g) => items[gameKey(g)];
  ReleaseInfo? forSeries(Movie m) => items[m.id];

  /// The library ids of the worlds and films that come out after [now]'s
  /// day: kept, but not to be offered for tonight yet. A world of which only
  /// the year (or the month) is known isn't out for that one ending: it's
  /// asked about a while longer (see [isAwaited]), until its day is known.
  Set<String> comingAfter(DateTime now) => {
    for (final MapEntry(:key, :value) in items.entries)
      if (value.date case final date?
          when _day(date).isAfter(_day(now)) ||
              key.startsWith('g:') &&
                  value.gameDay.vague &&
                  _day(now).difference(_day(date)) <= gameNewsFor)
        key.startsWith('g:') ? key.substring(2) : key,
  };

  /// The [most] of [list] to ask about now: the ones never asked first, then
  /// those asked longest ago, so in the end every one has its turn.
  List<T> turnOf<T>(
    Iterable<T> list,
    String Function(T) keyOf, {
    required int most,
  }) {
    int last(T x) => items[keyOf(x)]?.askedAt?.millisecondsSinceEpoch ?? 0;
    final order = list.indexed.toList()
      ..sort((a, b) {
        final byTurn = last(a.$2).compareTo(last(b.$2));
        return byTurn != 0 ? byTurn : a.$1.compareTo(b.$1);
      });
    return [for (final (_, x) in order.take(most)) x];
  }

  /// Asked again after this long.
  static const fresh = Duration(hours: 12);

  /// One from the future too (the phone's clock was ahead for a while): it
  /// wouldn't be asked again until that day came.
  bool isStale(DateTime now) =>
      checkedAt == null ||
      checkedAt!.isAfter(now) ||
      now.difference(checkedAt!) >= fresh;

  String encode() => jsonEncode({
    if (checkedAt != null) 'at': checkedAt!.toIso8601String(),
    'items': {for (final e in items.entries) e.key: e.value.toJson()},
  });

  static ReleaseCache parse(String? raw) {
    if (raw == null || raw.isEmpty) return const ReleaseCache();
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final items = j['items'] as Map<String, dynamic>? ?? const {};
      return ReleaseCache(
        checkedAt: DateTime.tryParse(j['at'] as String? ?? ''),
        items: {
          for (final e in items.entries)
            e.key: ReleaseInfo.fromJson(e.value as Map<String, dynamic>),
        },
      );
    } on Object {
      return const ReleaseCache();
    }
  }
}

enum EstrenoKind {
  /// A game the Controller was waiting for came out.
  game,

  /// A series they follow has a new episode.
  episode,
}

/// Something awaited that has just come out.
class Estreno {
  const Estreno({
    required this.kind,
    required this.id,
    required this.title,
    required this.date,
    this.season,
    this.episode,
  });

  final EstrenoKind kind;

  /// The game's or the series' library id.
  final String id;
  final String title;
  final DateTime date;
  final int? season;
  final int? episode;

  /// One per release: a series' next episode is a new one.
  String get key => kind == EstrenoKind.game ? 'g:$id' : '$id@${_ymd(date)}';
}

/// How long something just out stays news.
const gameNewsFor = Duration(days: 14);
const episodeNewsFor = Duration(days: 7);

/// Series the Controller follows: ones being watched, and ones seen whole
/// (waiting for more).
bool isFollowed(Movie m) =>
    m.isSeries &&
    m.tmdbId != null &&
    (m.status == MovieStatus.viendo || m.status == MovieStatus.vista);

/// Games worth asking about: waiting in the library, from IGDB, and not
/// known to be out long ago.
bool isAwaited(Game g, ReleaseInfo? info, DateTime now) {
  if (g.status != GameStatus.pendiente || g.igdbId == null) return false;
  final date = info?.date;
  return date == null || _day(now).difference(_day(date)) <= gameNewsFor;
}

/// Films worth asking about: waiting to be seen, from TMDB, and of this
/// year or later (or of no year yet), until a while after they're out.
bool isAwaitedFilm(Movie m, ReleaseInfo? info, DateTime now) {
  if (m.isSeries || m.tmdbId == null || m.status != MovieStatus.porVer) {
    return false;
  }
  if (m.year case final year? when year < now.year) return false;
  final date = info?.date;
  return date == null || _day(now).difference(_day(date)) <= gameNewsFor;
}

enum UpcomingKind { game, film, episode }

/// Something awaited with a day to it, from today on.
class Upcoming {
  const Upcoming({
    required this.kind,
    required this.id,
    required this.title,
    required this.date,
    this.precision = DatePrecision.day,
    this.cover,
  });

  final UpcomingKind kind;

  /// The game's, the film's or the series' library id.
  final String id;
  final String title;
  final DateTime date;

  /// The game's cover, or the poster's path in TMDB.
  final String? cover;

  /// How well [date] is known: less than a day, it's the last one of its
  /// month, quarter or year.
  final DatePrecision precision;

  /// How many days away it is: 0, today.
  int daysFrom(DateTime now) =>
      (_day(date).difference(_day(now)).inHours / 24).round();
}

/// What the Controller is waiting for, by day, the soonest first: pending
/// games, films to see and the next episode of the series they follow.
/// Those of which only the year (or the month) is known go last in it.
List<Upcoming> upcoming({
  required List<Game> games,
  required List<Movie> movies,
  required ReleaseCache cache,
  required DateTime now,
}) {
  bool ahead(DateTime? d) => d != null && !_day(d).isBefore(_day(now));
  return [
    for (final g in games)
      if (g.status == GameStatus.pendiente)
        if (cache.forGame(g)?.date case final date? when ahead(date))
          Upcoming(
            kind: UpcomingKind.game,
            id: g.id,
            title: g.title,
            date: date,
            precision: cache.forGame(g)!.gameDay,
            cover: g.coverUrl,
          ),
    for (final m in movies)
      if (isFollowed(m))
        if (cache.forSeries(m)?.next case final date? when ahead(date))
          Upcoming(
            kind: UpcomingKind.episode,
            id: m.id,
            title: m.title,
            date: date,
            cover: m.poster,
          ),
    for (final m in movies)
      if (!m.isSeries && m.status == MovieStatus.porVer)
        if (cache.items[m.id]?.date case final date? when ahead(date))
          Upcoming(
            kind: UpcomingKind.film,
            id: m.id,
            title: m.title,
            date: date,
            cover: m.poster,
          ),
  ]..sort((a, b) {
    final byDay = _day(a.date).compareTo(_day(b.date));
    return byDay != 0 ? byDay : a.title.compareTo(b.title);
  });
}

/// What came out lately of what the Controller was waiting for, newest
/// first. Only what came out after the day they added it: adding something
/// already out is no news. Nor is a year ending for a world of which only
/// that year was known.
List<Estreno> estrenos({
  required List<Game> games,
  required List<Movie> movies,
  required ReleaseCache cache,
  required DateTime now,
}) {
  final today = _day(now);
  bool recent(DateTime date, DateTime added, Duration window) {
    final d = _day(date);
    return !d.isAfter(today) &&
        today.difference(d) <= window &&
        d.isAfter(_day(added));
  }

  final out = <Estreno>[
    for (final g in games)
      if (g.status == GameStatus.pendiente)
        if (cache.forGame(g) case ReleaseInfo(
          :final date?,
          gameDay: DatePrecision.day,
        ))
          if (recent(date, g.addedAt, gameNewsFor))
            Estreno(
              kind: EstrenoKind.game,
              id: g.id,
              title: g.title,
              date: date,
            ),
    for (final m in movies)
      if (isFollowed(m))
        if (cache.forSeries(m) case final info?)
          if (info.date case final date?)
            if (recent(date, m.addedAt, episodeNewsFor))
              Estreno(
                kind: EstrenoKind.episode,
                id: m.id,
                title: m.title,
                date: date,
                season: info.season,
                episode: info.episode,
              ),
  ]..sort((a, b) => b.date.compareTo(a.date));
  return out;
}

/// The keys already seen, as kept in prefs (one per line).
Set<String> parseSeen(String? raw) =>
    raw == null || raw.isEmpty ? <String>{} : raw.split('\n').toSet();

String encodeSeen(Iterable<String> keys) => keys.join('\n');
