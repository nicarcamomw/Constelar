import 'dart:math' as math;

import '../logic/seron.dart';
import '../sunny/movie.dart';
import '../sunny/solen.dart';
import 'travesia.dart';

/// How far one of Sunny's Travesías has come.
///
/// Movies are told by the library: each viewing keeps its date, and one
/// moved to another day counts on that day. A series keeps no date per
/// episode, but the ledger does: its Solen line of each day, a Solen a
/// minute.
///
/// A movie marked as seen when it's added counts: that's how one just seen
/// is told. A series added already finished doesn't: it wasn't watched in
/// that moment.
abstract final class SunnyProgress {
  /// The most a day of episodes gives, in minutes: telling a new series
  /// where you are in it ("episode 40") isn't a day of 30 hours.
  static const maxEpisodeMinutesPerDay = 8 * 60;

  /// Movies from before this year are old light: Buscar's "Clásicos".
  static const classicBefore = 1990;

  static int of(
    Travesia t,
    Iterable<SeronEntry> ledger,
    Iterable<Movie> movies,
  ) {
    bool within(DateTime d) => !d.isBefore(t.start) && d.isBefore(t.end);
    final seen = [
      for (final m in movies)
        if (!m.isSeries)
          for (final at in m.viewings)
            if (within(at)) (movie: m, at: at),
    ];
    return switch (t.kind) {
      TravesiaKind.peliculas => seen.length,
      TravesiaKind.clasico =>
        seen
            .where((s) => (s.movie.year ?? classicBefore) < classicBefore)
            .length,
      TravesiaKind.horasSunny =>
        (seen.fold(
                  0,
                  (sum, s) =>
                      sum + (s.movie.runtime ?? SolenRules.defaultMinutes),
                ) +
                _episodes(ledger, movies, within).values.fold(
                  0,
                  (sum, m) => sum + math.min(m, maxEpisodeMinutesPerDay),
                )) ~/
            60,
      TravesiaKind.diasSunny => {
        for (final s in seen) _dayOf(s.at),
        ..._episodes(ledger, movies, within).keys,
      }.length,
      TravesiaKind.serie => _finished(movies, within).length,
      TravesiaKind.generoSunny =>
        seen.where((s) => s.movie.genres.contains(t.genre)).length +
            _finished(
              movies,
              within,
            ).where((m) => m.genres.contains(t.genre)).length,
      TravesiaKind.guardada => _woken(t, ledger, movies, within),
      // Tsuki's.
      _ => 0,
    };
  }

  static DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  /// A series that was already finished when it was added.
  static bool _broughtDone(Movie m) =>
      m.isSeries &&
      m.seenAt != null &&
      m.seenAt!.difference(m.addedAt).abs() < const Duration(seconds: 2);

  /// The series finished in the period.
  static Iterable<Movie> _finished(
    Iterable<Movie> movies,
    bool Function(DateTime) within,
  ) => movies.where(
    (m) =>
        m.isSeries &&
        m.status.isSeen &&
        m.seenAt != null &&
        within(m.seenAt!) &&
        !_broughtDone(m),
  );

  /// Minutes of episodes in the period, by day.
  static Map<DateTime, int> _episodes(
    Iterable<SeronEntry> ledger,
    Iterable<Movie> movies,
    bool Function(DateTime) within,
  ) {
    final brought = {
      for (final m in movies)
        if (_broughtDone(m)) _episodesKey(m),
    };
    final out = <DateTime, int>{};
    for (final e in ledger) {
      if (e.source != SeronSource.solenEpisodios ||
          !within(e.at) ||
          brought.contains(e.key)) {
        continue;
      }
      out.update(_dayOf(e.at), (m) => m + e.amount, ifAbsent: () => e.amount);
    }
    return out;
  }

  static String _episodesKey(Movie m) =>
      '${SeronSource.solenEpisodios.name}:${SolenRules.workKey(m)}';

  /// Titles that were already waiting when the period began and were seen
  /// (a series: begun) for the first time in it.
  static int _woken(
    Travesia t,
    Iterable<SeronEntry> ledger,
    Iterable<Movie> movies,
    bool Function(DateTime) within,
  ) {
    final begun = <String, DateTime>{};
    for (final e in ledger) {
      if (e.source != SeronSource.solenEpisodios) continue;
      final was = begun[e.key];
      if (was == null || e.at.isBefore(was)) begun[e.key] = e.at;
    }
    return movies.where((m) {
      if (!m.addedAt.isBefore(t.start)) return false;
      final first = m.isSeries ? begun[_episodesKey(m)] ?? m.seenAt : m.seenAt;
      return first != null && within(first);
    }).length;
  }
}

/// Makes Sunny's Travesías of each period, from what's in its library: how
/// much is asked adapts as Tsuki's does, the genre comes from what's
/// waiting, and only who has a series near its end is asked to finish one.
abstract final class SunnyPlanner {
  /// Episodes left with which a series can still be finished in a month.
  static const _nearEpisodes = 30;

  /// And in a week.
  static const _soonEpisodes = 10;

  /// [history]: earlier Travesías of either world, any order.
  static List<Travesia> plan(
    TravesiaPeriod p,
    List<Movie> movies,
    Iterable<Travesia> history,
  ) {
    final key = p.keyIn(sunny: true);
    final rnd = math.Random(
      key.codeUnits.fold<int>(7, (h, c) => (h * 31 + c) & 0x7fffffff),
    );
    Travesia make(
      int slot,
      TravesiaKind kind,
      int target,
      int reward, {
      String? genre,
    }) => Travesia(
      id: '$key:$slot',
      span: p.span,
      kind: kind,
      target: target,
      reward: (reward / 25).round() * 25,
      start: p.start,
      end: p.end,
      genre: genre,
    );
    int next(
      TravesiaKind kind, {
      required int first,
      required int step,
      required int min,
      required int max,
    }) => TravesiaPlanner.nextTarget(
      history,
      p.span,
      kind,
      first: first,
      step: step,
      min: min,
      max: max,
    );

    final waiting = [
      for (final m in movies)
        if (m.status == MovieStatus.porVer) m,
    ];
    // Kept from before the period: one kept in it wouldn't count.
    final kept = waiting.any((m) => m.addedAt.isBefore(p.start));
    final watching = [
      for (final m in movies)
        if (m.isSeries && m.status == MovieStatus.viendo) m,
    ];
    // One that can be finished in a month; of one whose length nobody knows
    // it can't be said.
    bool endsWithin(int episodes) => watching.any(
      (m) => switch (m.episodes) {
        final all? => all - m.episodesSeen <= episodes,
        null => false,
      },
    );
    // Who only keeps series isn't asked for movies.
    final hasFilms = movies.any((m) => !m.isSeries);

    if (p.span == TravesiaSpan.semana) {
      Travesia hours(int slot) {
        final n = next(
          TravesiaKind.horasSunny,
          first: 4,
          step: 2,
          min: 2,
          max: 16,
        );
        return make(slot, TravesiaKind.horasSunny, n, 100 + n * 20);
      }

      Travesia films(int slot) {
        final n = next(
          TravesiaKind.peliculas,
          first: 2,
          step: 1,
          min: 1,
          max: 6,
        );
        return make(slot, TravesiaKind.peliculas, n, 75 + n * 75);
      }

      final days = next(
        TravesiaKind.diasSunny,
        first: 3,
        step: 1,
        min: 2,
        max: 5,
      );
      return [
        if (hasFilms) films(0) else hours(0),
        make(1, TravesiaKind.diasSunny, days, 100 + days * 40),
        if (kept)
          make(2, TravesiaKind.guardada, 1, 250)
        else if (hasFilms)
          hours(2)
        else if (endsWithin(_soonEpisodes))
          make(2, TravesiaKind.serie, 1, 300)
        else
          // Nothing else to ask of them: one, for a change.
          make(2, TravesiaKind.peliculas, 1, 150),
      ];
    }

    final hours = next(
      TravesiaKind.horasSunny,
      first: 12,
      step: 4,
      min: 6,
      max: 60,
    );
    final days = next(
      TravesiaKind.diasSunny,
      first: 10,
      step: 2,
      min: 6,
      max: 20,
    );
    final genres = {
      for (final m in [...waiting, ...watching]) ?m.genres.firstOrNull,
    }.toList()..sort();
    final films = next(
      TravesiaKind.peliculas,
      first: 5,
      step: 2,
      min: 3,
      max: 20,
    );
    return [
      make(0, TravesiaKind.horasSunny, hours, 400 + hours * 10),
      if (endsWithin(_nearEpisodes))
        make(1, TravesiaKind.serie, 1, 700)
      else if (hasFilms || movies.isEmpty)
        make(1, TravesiaKind.clasico, 1, 500)
      else
        make(1, TravesiaKind.diasSunny, days, 200 + days * 30),
      if (genres.isNotEmpty)
        make(
          2,
          TravesiaKind.generoSunny,
          1,
          600,
          genre: genres[rnd.nextInt(genres.length)],
        )
      else
        make(2, TravesiaKind.peliculas, films, 400 + films * 50),
    ];
  }
}
