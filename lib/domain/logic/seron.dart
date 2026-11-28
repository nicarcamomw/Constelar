import '../entities/game.dart';

/// Seron: the energy playing gives off. It only accumulates.
///
/// PROVISIONAL (Fase 1): computed from the library as it is now. Fase 3
/// replaces this with a ledger of events (finishing, 100 %, streaks,
/// Travesías) so Seron never goes down when a game changes status.
abstract final class SeronRules {
  static const perHour = 10;
  static const finished = 500;
  static const completed = 800; // replaces [finished], not on top of it
  static const added = 20;

  static int ofGame(Game g) {
    var s = added + (g.hours * perHour).round();
    if (g.status == GameStatus.completo) {
      s += completed;
    } else if (g.status == GameStatus.terminado) {
      s += finished;
    }
    return s;
  }

  static int of(Iterable<Game> games) => games.fold(0, (sum, g) => sum + ofGame(g));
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
