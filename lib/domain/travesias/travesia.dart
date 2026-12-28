import 'dart:math' as math;

import '../entities/game.dart';
import '../logic/festivity.dart';
import '../logic/library_query.dart' show normalize;
import '../logic/racha.dart' show ArrivalFilter;
import '../logic/seron.dart';
import '../sky/sky_map.dart';

/// How long a Travesía lasts: a week, a month, or a festivity (see
/// season_travesias.dart). Stored by index: only add to the end.
enum TravesiaSpan { semana, mes, temporada }

/// What a Travesía asks. Stored by index: only add to the end.
enum TravesiaKind {
  /// Add hours across the library.
  horas,

  /// Add hours on different days.
  dias,

  /// Finish worlds.
  terminar,

  /// Take worlds to 100 %.
  completar,

  /// Finish a world of a genre.
  genero,

  // ── Sunny's (see sunny_travesias.dart). ──

  /// See movies.
  peliculas,

  /// Add hours of movies and episodes.
  horasSunny,

  /// See something on different days.
  diasSunny,

  /// Finish a series.
  serie,

  /// See a movie, or finish a series, of a genre.
  generoSunny,

  /// See (or begin, a series) something that was already waiting.
  guardada,

  /// See a movie from before 1990.
  clasico;

  /// Sunny's: paid in Solen.
  bool get isSunny => index >= peliculas.index;
}

/// A week (Monday to Monday), a month or a festivity, in local time.
class TravesiaPeriod {
  const TravesiaPeriod._(this.span, this.start, this.end, [this.festivity]);

  factory TravesiaPeriod.week(DateTime now) {
    // By the calendar, not 24 hours at a time: a day the clocks change
    // has 23 or 25.
    final start = DateTime(
      now.year,
      now.month,
      now.day - (now.weekday - DateTime.monday),
    );
    return TravesiaPeriod._(
      TravesiaSpan.semana,
      start,
      DateTime(start.year, start.month, start.day + 7),
    );
  }

  factory TravesiaPeriod.month(DateTime now) => TravesiaPeriod._(
    TravesiaSpan.mes,
    DateTime(now.year, now.month),
    DateTime(now.year, now.month + 1),
  );

  /// The festivity [now] is in; null the rest of the year.
  static TravesiaPeriod? season(DateTime now) {
    final festivity = Festivity.at(now), span = Festivity.spanAt(now);
    if (festivity == null || span == null) return null;
    return TravesiaPeriod._(
      TravesiaSpan.temporada,
      span.start,
      span.end,
      festivity,
    );
  }

  final TravesiaSpan span;
  final DateTime start;
  final DateTime end;

  /// For [TravesiaSpan.temporada].
  final Festivity? festivity;

  /// `S2026-11-23` (the Monday), `M2026-11` or `F2026-christmas` (the year
  /// it begins in).
  String get key {
    String two(int n) => n.toString().padLeft(2, '0');
    return switch (span) {
      TravesiaSpan.semana =>
        'S${start.year}-${two(start.month)}-${two(start.day)}',
      TravesiaSpan.mes => 'M${start.year}-${two(start.month)}',
      TravesiaSpan.temporada => 'F${start.year}-${festivity!.wire}',
    };
  }

  /// What its Travesías' ids start with in each world: Tsuki's `S2026-11-23`
  /// as ever, Sunny's `sunny:S2026-11-23`.
  String keyIn({required bool sunny}) => sunny ? 'sunny:$key' : key;

  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);
}

/// A challenge for a week or a month, made from the Controller's library.
/// Done once its progress reaches [target]; pays [reward] Seron (Solen,
/// Sunny's) once.
class Travesia {
  const Travesia({
    required this.id,
    required this.span,
    required this.kind,
    required this.target,
    required this.reward,
    required this.start,
    required this.end,
    this.genre,
    this.completedAt,
    this.seenAt,
  });

  /// The period's key and a slot: `S2026-11-23:0`, `sunny:S2026-11-23:0`.
  final String id;
  final TravesiaSpan span;
  final TravesiaKind kind;
  final int target;
  final int reward;
  final DateTime start;
  final DateTime end;

  /// For [TravesiaKind.genero], and [TravesiaKind.generoSunny] (a key of
  /// MovieGenres).
  final String? genre;
  final DateTime? completedAt;

  /// When its "cumplida" notice was shown.
  final DateTime? seenAt;

  /// The festivity it belongs to, as its id says (`F2026-christmas:0`): the
  /// id is what every phone and the cloud already keep.
  Festivity? get festivity {
    if (span != TravesiaSpan.temporada) return null;
    final name = _season.firstMatch(id)?.group(1);
    for (final f in Festivity.values) {
      if (f.wire == name) return f;
    }
    return null;
  }

  static final _season = RegExp(r'(?:^|:)F\d{4}-([a-z]+):');

  bool get isDone => completedAt != null;
  bool get isSunny => kind.isSunny;
  bool isLive(DateTime now) => !now.isBefore(start) && now.isBefore(end);

  /// Whether it can still be found done at [now]: while it's on, and the day
  /// after it ends. What was done on its last night may only be known then
  /// (the +1 of the home screen, another phone's hours).
  bool canPay(DateTime now) =>
      !now.isBefore(start) &&
      now.isBefore(DateTime(end.year, end.month, end.day + 1));

  Travesia completed(DateTime at) => Travesia(
    id: id,
    span: span,
    kind: kind,
    target: target,
    reward: reward,
    start: start,
    end: end,
    genre: genre,
    completedAt: at,
    seenAt: seenAt,
  );

  /// The same Travesía as [mine] on this phone and [theirs] in the cloud
  /// made one: the plan already done, or else the cloud's, so every phone
  /// ends up with the same; done, and its notice shown, if it was on either.
  static Travesia join(Travesia mine, Travesia theirs) {
    final plan = mine.isDone && !theirs.isDone ? mine : theirs;
    DateTime? first(DateTime? a, DateTime? b) =>
        a == null || (b != null && b.isBefore(a)) ? b : a;
    return Travesia(
      id: plan.id,
      span: plan.span,
      kind: plan.kind,
      target: plan.target,
      reward: plan.reward,
      start: plan.start,
      end: plan.end,
      genre: plan.genre,
      completedAt: first(mine.completedAt, theirs.completedAt),
      seenAt: first(mine.seenAt, theirs.seenAt),
    );
  }

  /// The ledger line that pays it. Its title is the Travesía's id, so the
  /// line can be told in any language later.
  SeronCredit credit(DateTime at) => SeronCredit(
    key: 'travesia:$id',
    source: isSunny ? SeronSource.solenTravesia : SeronSource.travesia,
    amount: reward,
    title: id,
    at: at,
  );

  @override
  bool operator ==(Object other) =>
      other is Travesia &&
      other.id == id &&
      other.span == span &&
      other.kind == kind &&
      other.target == target &&
      other.reward == reward &&
      other.start == start &&
      other.end == end &&
      other.genre == genre &&
      other.completedAt == completedAt &&
      other.seenAt == seenAt;

  @override
  int get hashCode => Object.hash(
    id,
    span,
    kind,
    target,
    reward,
    start,
    end,
    genre,
    completedAt,
    seenAt,
  );
}

/// How far a Travesía of Tsuki's has come, read from the Seron ledger: every hour,
/// star and 100 % there carries its date.
///
/// What a world brings when it's added (the hours already played, being
/// already finished) isn't travel done in the period: only what happens
/// after it arrived counts.
abstract final class TravesiaProgress {
  /// [arrivals]: what the worlds brought, if it was already read (it's the
  /// same for every Travesía).
  static int of(
    Travesia t,
    Iterable<SeronEntry> ledger,
    Iterable<Game> games, {
    ArrivalFilter? arrivals,
  }) {
    final brought = (arrivals ?? ArrivalFilter.of(games, ledger)).brought;

    final inPeriod = [
      for (final e in ledger)
        if (!e.at.isBefore(t.start) && e.at.isBefore(t.end) && !brought(e)) e,
    ];
    Iterable<SeronEntry> by(SeronSource s) =>
        inPeriod.where((e) => e.source == s);
    return switch (t.kind) {
      TravesiaKind.horas =>
        by(SeronSource.horas).fold(0, (sum, e) => sum + e.amount) ~/
            SeronRules.perHour,
      TravesiaKind.dias => {
        for (final e in by(SeronSource.horas))
          DateTime(e.at.year, e.at.month, e.at.day),
      }.length,
      TravesiaKind.terminar => by(SeronSource.estrella).length,
      TravesiaKind.completar => by(SeronSource.completo).length,
      TravesiaKind.genero => _finishedIn(
        t.genre ?? '',
        by(SeronSource.estrella),
        games,
      ),
      // Sunny's: see SunnyProgress.
      _ => 0,
    };
  }

  /// Stars of the period whose world is of [genre]. The ledger knows worlds
  /// by key (`estrella:igdb:1942`); the library says their genres.
  static int _finishedIn(
    String genre,
    Iterable<SeronEntry> stars,
    Iterable<Game> games,
  ) {
    final n = normalize(genre);
    final genresOf = {for (final g in games) SeronRules.worldKey(g): g.genres};
    return stars.where((e) {
      final world = e.key.substring(e.key.indexOf(':') + 1);
      return (genresOf[world] ?? const []).any((x) => normalize(x) == n);
    }).length;
  }
}

/// Makes each period's Travesías. The hours asked adapt: they start easy
/// and grow while the Controller keeps up, and ease off when they don't.
/// The genre comes from what they're playing or have waiting.
abstract final class TravesiaPlanner {
  /// [history]: earlier Travesías, any order.
  static List<Travesia> plan(
    TravesiaPeriod p,
    List<Game> games,
    Iterable<Travesia> history,
  ) {
    final rnd = math.Random(
      p.key.codeUnits.fold<int>(7, (h, c) => (h * 31 + c) & 0x7fffffff),
    );
    Travesia make(
      int slot,
      TravesiaKind kind,
      int target,
      int reward, {
      String? genre,
    }) => Travesia(
      id: '${p.key}:$slot',
      span: p.span,
      kind: kind,
      target: target,
      reward: reward,
      start: p.start,
      end: p.end,
      genre: genre,
    );

    if (p.span == TravesiaSpan.semana) {
      final hours = nextTarget(
        history,
        TravesiaSpan.semana,
        TravesiaKind.horas,
        first: 5,
        step: 2,
        min: 3,
        max: 20,
      );
      final days = nextTarget(
        history,
        TravesiaSpan.semana,
        TravesiaKind.dias,
        first: 3,
        step: 1,
        min: 2,
        max: 5,
      );
      return [
        make(0, TravesiaKind.horas, hours, _round(100 + hours * 15)),
        make(1, TravesiaKind.dias, days, _round(100 + days * 40)),
        make(2, TravesiaKind.terminar, 1, 300),
      ];
    }

    final hours = nextTarget(
      history,
      TravesiaSpan.mes,
      TravesiaKind.horas,
      first: 15,
      step: 5,
      min: 8,
      max: 80,
    );
    final waiting = {
      for (final g in games)
        if (g.status == GameStatus.jugando || g.status == GameStatus.pendiente)
          if (SkyMap.primaryGenre(g) case final genre
              when genre != SkyMap.errantes)
            genre,
    }.toList()..sort();
    return [
      make(0, TravesiaKind.horas, hours, _round(400 + hours * 10)),
      make(1, TravesiaKind.terminar, 2, 700),
      if (waiting.isNotEmpty)
        make(
          2,
          TravesiaKind.genero,
          1,
          600,
          genre: waiting[rnd.nextInt(waiting.length)],
        )
      else
        make(2, TravesiaKind.completar, 1, 900),
    ];
  }

  /// The last Travesía of this span and kind sets the next: done, one
  /// [step] harder; missed, half a step easier. [first] with none before.
  static int nextTarget(
    Iterable<Travesia> history,
    TravesiaSpan span,
    TravesiaKind kind, {
    required int first,
    required int step,
    required int min,
    required int max,
  }) {
    Travesia? last;
    for (final t in history) {
      if (t.span == span &&
          t.kind == kind &&
          (last == null || t.start.isAfter(last.start))) {
        last = t;
      }
    }
    if (last == null) return first;
    final next = last.isDone
        ? last.target + step
        : last.target - (step / 2).ceil();
    return next.clamp(min, max);
  }

  /// Rewards land on 25s.
  static int _round(int n) => (n / 25).round() * 25;
}
