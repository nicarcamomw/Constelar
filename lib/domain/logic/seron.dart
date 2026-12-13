import 'dart:math' as math;

import '../entities/game.dart';
import 'library_query.dart' show normalize;

/// Where a piece of Seron came from.
enum SeronSource {
  /// A world entered the library.
  mundo,

  /// Hours spent crossing a world.
  horas,

  /// A world became a star (finished).
  estrella,

  /// A world shines whole (100 %), on top of [estrella].
  completo,

  /// A Travesía was completed; the title holds its id.
  travesia,

  /// A streak reached a milestone; the title holds its days.
  /// (Stored by index: only add to the end.)
  racha,

  // ── Solen, Sunny's energy (lib/domain/sunny/solen.dart). It shares the
  // ledger but never Seron's total: each world has its own level. ──

  /// A movie or series entered Sunny's library.
  solenObra,

  /// A movie was seen, or a series finished.
  solenVista,

  /// A movie seen again (a few times count).
  solenRevista,

  /// A review written.
  solenResena,

  /// A series' episodes, as they are seen.
  solenEpisodios,

  /// A streak reached a milestone, paid in Solen too: the flame is shared,
  /// so each world gets its light. The title holds its days.
  solenRacha;

  /// Sunny's lines: Solen, not Seron.
  bool get isSolen => index >= solenObra.index;
}

/// What a world is owed, at least: the ledger tops each [key] up to
/// [amount] and never takes anything back.
class SeronCredit {
  const SeronCredit({
    required this.key,
    required this.source,
    required this.amount,
    required this.title,
    required this.at,
  });

  /// One per world and source, e.g. `estrella:igdb:1942`.
  final String key;
  final SeronSource source;
  final int amount;
  final String title;

  /// When it was earned, as best the library knows.
  final DateTime at;
}

/// One line of the ledger: Seron that was added and stays.
class SeronEntry {
  const SeronEntry({
    required this.key,
    required this.source,
    required this.amount,
    required this.title,
    required this.at,
  });

  final String key;
  final SeronSource source;

  /// What this line added (always > 0).
  final int amount;
  final String title;
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is SeronEntry &&
      other.key == key &&
      other.source == source &&
      other.amount == amount &&
      other.title == title &&
      other.at == at;

  @override
  int get hashCode => Object.hash(key, source, amount, title, at);
}

/// Seron: the energy crossing worlds gives off. It only accumulates.
///
/// The library says what each world is owed ([creditsFor]); the ledger keeps
/// the highest it ever was. Deleting a world, leaving the sky or lowering the
/// hours never takes Seron back, and adding the same world again doesn't pay
/// twice (worlds are known by their IGDB id, or by their title).
abstract final class SeronRules {
  static const perHour = 10;
  static const added = 20;
  static const finished = 500;

  /// On top of [finished]: a world at 100 % is worth 800 in all.
  static const completedBonus = 300;
  static const completed = finished + completedBonus;

  /// The same world twice is one world.
  static String worldKey(Game g) =>
      g.igdbId != null ? 'igdb:${g.igdbId}' : 'titulo:${normalize(g.title)}';

  static List<SeronCredit> creditsFor(Game g, DateTime now) {
    final w = worldKey(g);
    final hours = (g.hours * perHour).round();
    // The library's own dates, so a first ledger tells the real story; never in the future.
    DateTime when(DateTime d) => d.isAfter(now) ? now : d;
    SeronCredit credit(SeronSource s, int amount, DateTime at) => SeronCredit(
      key: '${s.name}:$w',
      source: s,
      amount: amount,
      title: g.title,
      at: when(at),
    );
    return [
      credit(SeronSource.mundo, added, g.addedAt),
      if (hours > 0) credit(SeronSource.horas, hours, g.updatedAt),
      if (g.status.isStar)
        credit(SeronSource.estrella, finished, g.finishedAt ?? g.updatedAt),
      if (g.status == GameStatus.completo)
        credit(SeronSource.completo, completedBonus, g.updatedAt),
    ];
  }

  /// Every world's credits; a world in the library twice counts once, at its best.
  static List<SeronCredit> creditsForAll(Iterable<Game> games, DateTime now) {
    final best = <String, SeronCredit>{};
    for (final g in games) {
      for (final c in creditsFor(g, now)) {
        final old = best[c.key];
        if (old == null || c.amount > old.amount) best[c.key] = c;
      }
    }
    return best.values.toList();
  }

  /// What the ledger must add so each key reaches its credit. [credited] is
  /// what each key already holds.
  static List<SeronEntry> topUp(
    Iterable<SeronCredit> credits,
    Map<String, int> credited,
  ) => [
    for (final c in credits)
      if (c.amount > (credited[c.key] ?? 0))
        SeronEntry(
          key: c.key,
          source: c.source,
          amount: c.amount - (credited[c.key] ?? 0),
          title: c.title,
          at: c.at,
        ),
  ];

  /// The lines of one key as two phones have them, joined, oldest first. Each
  /// side tells how the key grew; the result grows through both, keeping the
  /// days, and ends at the higher of the two: never less, and nothing twice.
  static List<SeronEntry> weave(
    Iterable<SeronEntry> mine,
    Iterable<SeronEntry> theirs,
  ) {
    List<(int, SeronEntry)> grown(Iterable<SeronEntry> side) {
      var sum = 0;
      return [
        for (final e in [...side]..sort((a, b) => a.at.compareTo(b.at)))
          (sum += e.amount, e),
      ];
    }

    // To the second, as the phone keeps them.
    int second(SeronEntry e) => e.at.millisecondsSinceEpoch ~/ 1000;
    final steps = [...grown(mine), ...grown(theirs)]
      ..sort((a, b) {
        final byTime = second(a.$2).compareTo(second(b.$2));
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    final out = <SeronEntry>[];
    var reached = 0;
    for (final (total, e) in steps) {
      if (total <= reached) continue;
      out.add(
        SeronEntry(
          key: e.key,
          source: e.source,
          amount: total - reached,
          title: e.title,
          at: e.at,
        ),
      );
      reached = total;
    }
    return out;
  }

  /// Whether two sides tell the same growth of a key.
  static bool sameGrowth(Iterable<SeronEntry> a, Iterable<SeronEntry> b) {
    final x = weave(a, const []), y = weave(b, const []);
    if (x.length != y.length) return false;
    for (var i = 0; i < x.length; i++) {
      if (x[i].amount != y[i].amount ||
          x[i].at.millisecondsSinceEpoch ~/ 1000 !=
              y[i].at.millisecondsSinceEpoch ~/ 1000) {
        return false;
      }
    }
    return true;
  }

  /// What the library would be worth from scratch. The real total is the
  /// ledger's, which is never lower.
  static int of(Iterable<Game> games) =>
      creditsForAll(games, DateTime(9999)).fold(0, (sum, c) => sum + c.amount);
}

/// A Controller's rank, by accumulated Seron. Names (in lib/l10n) are a proposal.
enum Rank {
  controlador(0),
  viajero(1000),
  cartografo(3000),
  archivista(7000),
  astronomo(15000),
  heraldo(30000),
  usurpador(60000);

  const Rank(this.threshold);
  final int threshold;

  static Rank of(int seron) => values.lastWhere((r) => seron >= r.threshold);

  Rank? get next => index + 1 < values.length ? values[index + 1] : null;
}

/// Where a Controller stands: rank, level and how far to the next of each.
class SeronStanding {
  SeronStanding(this.seron) : rank = Rank.of(seron), level = levelOf(seron);

  final int seron;
  final Rank rank;
  final int level;

  /// Seron a level starts at: 50·L·(L−1). Each level costs 100 more than the
  /// one before (100, 200, 300…), so the first ones come quickly and the
  /// high ones mean something. Lv. 5 at 1.000, Lv. 10 at 4.500, Lv. 20 at
  /// 19.000, Lv. 35 at 59.500.
  static int levelStart(int level) => 50 * level * (level - 1);

  static int levelOf(int seron) {
    if (seron <= 0) return 1;
    // The largest L with 50·L·(L−1) ≤ seron, then nudged for rounding.
    var l = ((1 + math.sqrt(1 + seron / 12.5)) / 2).floor();
    while (levelStart(l + 1) <= seron) {
      l++;
    }
    while (l > 1 && levelStart(l) > seron) {
      l--;
    }
    return l;
  }

  /// Seron still missing for the next level.
  int get toNextLevel => levelStart(level + 1) - seron;

  /// 0..1 through the current level.
  double get levelProgress =>
      (seron - levelStart(level)) / (levelStart(level + 1) - levelStart(level));

  int? get toNext => rank.next == null ? null : rank.next!.threshold - seron;

  /// 0..1 through the current rank.
  double get progress {
    final next = rank.next;
    if (next == null) return 1;
    return (seron - rank.threshold) / (next.threshold - rank.threshold);
  }
}
