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

  /// A Travesía was completed. (Stored by index: only add to the end.)
  travesia,

  /// A streak reached a milestone; the title holds its days.
  racha;

  /// How the ledger tells it.
  String describe(String title) => switch (this) {
        mundo => '$title entró a tu biblioteca',
        horas => 'Horas en $title',
        estrella => '$title se volvió estrella',
        completo => '$title brilla entero',
        travesia => 'Travesía cumplida: $title',
        racha => 'Racha de $title días',
      };
}

/// What a world is owed, at least: the ledger tops each [key] up to
/// [amount] and never takes anything back.
class SeronCredit {
  const SeronCredit({required this.key, required this.source, required this.amount, required this.title, required this.at});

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
  const SeronEntry({required this.key, required this.source, required this.amount, required this.title, required this.at});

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
  static String worldKey(Game g) => g.igdbId != null ? 'igdb:${g.igdbId}' : 'titulo:${normalize(g.title)}';

  static List<SeronCredit> creditsFor(Game g, DateTime now) {
    final w = worldKey(g);
    final hours = (g.hours * perHour).round();
    // The library's own dates, so a first ledger tells the real story; never in the future.
    DateTime when(DateTime d) => d.isAfter(now) ? now : d;
    SeronCredit credit(SeronSource s, int amount, DateTime at) =>
        SeronCredit(key: '${s.name}:$w', source: s, amount: amount, title: g.title, at: when(at));
    return [
      credit(SeronSource.mundo, added, g.addedAt),
      if (hours > 0) credit(SeronSource.horas, hours, g.updatedAt),
      if (g.status.isStar) credit(SeronSource.estrella, finished, g.finishedAt ?? g.updatedAt),
      if (g.status == GameStatus.completo) credit(SeronSource.completo, completedBonus, g.updatedAt),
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
  static List<SeronEntry> topUp(Iterable<SeronCredit> credits, Map<String, int> credited) => [
        for (final c in credits)
          if (c.amount > (credited[c.key] ?? 0))
            SeronEntry(key: c.key, source: c.source, amount: c.amount - (credited[c.key] ?? 0), title: c.title, at: c.at),
      ];

  /// What the library would be worth from scratch. The real total is the
  /// ledger's, which is never lower.
  static int of(Iterable<Game> games) =>
      creditsForAll(games, DateTime(9999)).fold(0, (sum, c) => sum + c.amount);
}

/// A Controller's rank, by accumulated Seron. Names are a proposal.
enum Rank {
  controlador('Controlador', 0),
  viajero('Viajero', 1000),
  cartografo('Cartógrafo', 3000),
  archivista('Archivista', 7000),
  astronomo('Astrónomo', 15000),
  heraldo('Heraldo', 30000),
  usurpador('Usurpador', 60000);

  const Rank(this.label, this.threshold);
  final String label;
  final int threshold;

  static Rank of(int seron) => values.lastWhere((r) => seron >= r.threshold);

  Rank? get next => index + 1 < values.length ? values[index + 1] : null;
}

/// Where a Controller stands: rank, level and how far to the next rank.
class SeronStanding {
  SeronStanding(this.seron) : rank = Rank.of(seron);

  final int seron;
  final Rank rank;

  /// One level every 500 Seron.
  int get level => seron ~/ 500 + 1;

  int? get toNext => rank.next == null ? null : rank.next!.threshold - seron;

  /// 0..1 through the current rank.
  double get progress {
    final next = rank.next;
    if (next == null) return 1;
    return (seron - rank.threshold) / (next.threshold - rank.threshold);
  }
}
