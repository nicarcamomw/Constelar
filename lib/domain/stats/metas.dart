import 'dart:convert';
import 'dart:math' as math;

import '../ambiente/ambiente.dart';
import '../entities/game.dart';
import '../logic/racha.dart' show ArrivalFilter;
import '../logic/seron.dart';
import '../sunny/movie.dart';

/// What a year's goal counts. Kept by name.
enum MetaKind {
  /// Worlds that became stars.
  mundos(Ambiente.tsuki, [6, 12, 24, 50]),

  /// Hours crossing worlds.
  horas(Ambiente.tsuki, [100, 200, 365, 500]),

  /// Movies seen, each counted once.
  peliculas(Ambiente.sunny, [12, 26, 52, 100]),

  /// Series finished.
  series(Ambiente.sunny, [3, 6, 12, 24]),

  /// Hours of movies and episodes.
  horasSunny(Ambiente.sunny, [50, 100, 200, 365]);

  const MetaKind(this.ambiente, this.usual);

  final Ambiente ambiente;

  /// The goals offered a touch away.
  final List<int> usual;

  bool get isHours => this == horas || this == horasSunny;

  /// How much one touch of + adds.
  int get step => isHours ? 10 : 1;

  static List<MetaKind> of(Ambiente ambiente) => [
    for (final k in values)
      if (k.ambiente == ambiente) k,
  ];
}

/// A goal for a year: so many of [kind]. [told]: its "Meta cumplida" was
/// already said.
class Meta {
  const Meta(this.year, this.kind, this.target, {this.told = false});

  final int year;
  final MetaKind kind;
  final int target;
  final bool told;

  static const most = 9999;

  String get id => '$year:${kind.name}';

  @override
  bool operator ==(Object other) =>
      other is Meta &&
      other.year == year &&
      other.kind == kind &&
      other.target == target &&
      other.told == told;

  @override
  int get hashCode => Object.hash(year, kind, target, told);
}

/// Every goal, of every year: at most one of a kind in each. Kept as text,
/// `{"2027:peliculas": {"n": 50}}`.
class Metas {
  const Metas([this._all = const {}]);

  final Map<String, Meta> _all;

  Iterable<Meta> get all => _all.values;
  bool get isEmpty => _all.isEmpty;

  Meta? find(int year, MetaKind kind) => _all['$year:${kind.name}'];

  /// A world's goals for [year], in their kinds' order.
  List<Meta> of(int year, Ambiente ambiente) => [
    for (final k in MetaKind.of(ambiente)) ?find(year, k),
  ];

  /// With [meta] set (in place of the one of its kind that year).
  Metas withMeta(Meta meta) => Metas({..._all, meta.id: meta});

  Metas without(int year, MetaKind kind) =>
      Metas({..._all}..remove('$year:${kind.name}'));

  /// What can't be read is left out: a goal is never worth a crash.
  static Metas parse(String? raw) {
    if (raw == null || raw.isEmpty) return const Metas();
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return const Metas();
    }
    if (json is! Map) return const Metas();
    final all = <String, Meta>{};
    for (final MapEntry(:key, :value) in json.entries) {
      final parts = '$key'.split(':');
      final year = int.tryParse(parts.first);
      final kind = MetaKind.values.asNameMap()[parts.last];
      final n = value is Map ? value['n'] : null;
      if (parts.length != 2 || year == null || kind == null) continue;
      if (n is! num || n < 1) continue;
      final meta = Meta(
        year,
        kind,
        math.min(n.toInt(), Meta.most),
        told: (value as Map)['told'] == true,
      );
      all[meta.id] = meta;
    }
    return Metas(all);
  }

  /// The same goals are always the same text, whatever the order they were
  /// set in.
  String encode() => jsonEncode({
    for (final id in _all.keys.toList()..sort())
      id: {'n': _all[id]!.target, if (_all[id]!.told) 'told': true},
  });

  /// This phone's goals and the cloud's made one, from what both had
  /// ([base]): what each changed stays; the same one changed on both is
  /// this phone's. That its "Meta cumplida" was said changes nothing: one
  /// told here and moved, or let go, there is as they left it there.
  static Metas join(Metas mine, Metas base, Metas theirs) {
    final out = <String, Meta>{};
    for (final id in {...theirs._all.keys, ...mine._all.keys}) {
      final a = mine._all[id], b = theirs._all[id], was = base._all[id];
      final meta = a?.target == was?.target ? b : a;
      if (meta == null) continue;
      // Said on either phone, it's said.
      final told = [a, b].any((m) => m?.target == meta.target && m!.told);
      out[id] = Meta(meta.year, meta.kind, meta.target, told: told);
    }
    return Metas(out);
  }

  /// The year whose goals are shown on [today]: this one's; in December,
  /// with none for it, the next one's.
  int yearAt(DateTime today, Ambiente ambiente) =>
      today.month == 12 && of(today.year, ambiente).isEmpty
      ? today.year + 1
      : today.year;

  /// The years there are goals for, or can be, oldest first: the next one
  /// from December on.
  List<int> yearsAt(DateTime today, Ambiente ambiente) => {
    for (final m in all)
      if (m.kind.ambiente == ambiente) m.year,
    today.year,
    if (today.month == 12) today.year + 1,
  }.toList()..sort();

  /// The year Inicio asks about on [today], from December 20th to January
  /// 20th; null the rest of the time.
  static int? askedAt(DateTime today) => switch ((today.month, today.day)) {
    (12, >= 20) => today.year + 1,
    (1, <= 20) => today.year,
    _ => null,
  };
}

/// How much of each kind a year has: the same counts as Tu año.
abstract final class MetaCount {
  static int mundos(int year, Iterable<Game> games) =>
      games.where((g) => g.status.isStar && g.finishedAt?.year == year).length;

  static int horas(
    int year,
    Iterable<Game> games,
    Iterable<SeronEntry> ledger, {
    ArrivalFilter? arrivals,
  }) {
    final filter = arrivals ?? ArrivalFilter.of(games, ledger);
    var seron = 0;
    for (final e in ledger) {
      if (e.source == SeronSource.horas &&
          e.at.year == year &&
          !filter.brought(e)) {
        seron += e.amount;
      }
    }
    return seron ~/ SeronRules.perHour;
  }

  static int peliculas(int year, Iterable<Movie> movies) => movies
      .where((m) => !m.isSeries && m.viewings.any((v) => v.year == year))
      .length;

  static int series(int year, Iterable<Movie> movies) => movies
      .where((m) => m.isSeries && m.status.isSeen && m.seenAt?.year == year)
      .length;

  static int horasSunny(
    int year,
    Iterable<Movie> movies,
    Iterable<SeronEntry> ledger,
  ) {
    var minutes = 0;
    for (final m in movies) {
      if (m.isSeries) continue;
      minutes +=
          (m.runtime ?? 0) * m.viewings.where((v) => v.year == year).length;
    }
    for (final e in ledger) {
      if (e.source == SeronSource.solenEpisodios && e.at.year == year) {
        minutes += e.amount;
      }
    }
    return minutes ~/ 60;
  }
}

/// How often one more is needed to get there.
enum MetaEvery {
  day,
  week,
  month,

  /// Less than one a month: one every so many.
  months,

  /// Only one, or hardly any time: so many left, no more.
  left,
}

/// Where a goal stands on a day.
class MetaPace {
  const MetaPace._({
    required this.done,
    required this.started,
    required this.ended,
    required this.onPace,
    required this.today,
    required this.every,
    required this.n,
  });

  final bool done;

  /// Its year has begun, and is over.
  final bool started;
  final bool ended;

  /// With at least what an even year would have by now.
  final bool onPace;

  /// How much of the year has gone, 0..1: where an even year would be.
  final double today;

  /// What gets there from here: [n] a day, a week, a month (rounded up),
  /// one every [n] months (rounded down), or [n] left.
  final MetaEvery every;
  final int n;

  factory MetaPace.of(Meta meta, int value, DateTime now) {
    int day(DateTime d) =>
        DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    final first = day(DateTime(meta.year));
    final next = day(DateTime(meta.year + 1));
    final length = next - first;
    final gone = (day(now) - first).clamp(0, length);
    // Today still counts.
    final daysLeft = length - gone;
    final left = math.max(0, meta.target - value);
    final perDay = daysLeft == 0 ? 0.0 : left / daysLeft;
    final (every, n) = switch (perDay) {
      _ when left == 0 || daysLeft == 0 => (MetaEvery.left, left),
      // The last stretch: a rhythm there would only sound impossible.
      _ when daysLeft < 31 || left == 1 => (MetaEvery.left, left),
      // Past one and a half of a span: a bare one, rounded up, would ask
      // for twice what's needed.
      >= 1.5 => (MetaEvery.day, perDay.ceil()),
      >= 1.5 / 7 => (MetaEvery.week, (perDay * 7).ceil()),
      >= 12 / 365 => (MetaEvery.month, (perDay * 365 / 12).ceil()),
      _ when daysLeft >= 60 => switch (daysLeft * 12 ~/ (365 * left)) {
        > 1 && final months => (MetaEvery.months, months),
        _ => (MetaEvery.month, 1),
      },
      _ => (MetaEvery.left, left),
    };
    return MetaPace._(
      done: value >= meta.target,
      started: gone > 0 || day(now) >= first,
      ended: day(now) >= next,
      onPace: value >= (meta.target * gone / length).floor(),
      today: gone / length,
      every: every,
      n: n,
    );
  }
}
