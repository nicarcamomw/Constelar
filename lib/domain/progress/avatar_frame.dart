import '../logic/seron.dart';

/// A frame around the Controller's avatar. Each rank opens one: the rank is
/// the only way to earn it. Stored by [name]: never rename one.
enum AvatarFrame {
  /// A plain ring of light: every Controller starts with it.
  luz(Rank.controlador),

  /// A thin orbit with a small moon going round.
  orbita(Rank.viajero),

  /// Compass ticks at the four winds.
  brujula(Rank.cartografo),

  /// Two rings, as if bound like an old book.
  archivo(Rank.archivista),

  /// Small stars set around the ring.
  constelacion(Rank.astronomo),

  /// Rays reaching out, like a herald's sun.
  heraldo(Rank.heraldo),

  /// A crown of embers: deep Seron burning.
  brasa(Rank.usurpador);

  const AvatarFrame(this.rank);

  /// The rank that opens it.
  final Rank rank;

  bool unlockedBy(Rank r) => r.index >= rank.index;

  static AvatarFrame byName(String? name) =>
      values.firstWhere((f) => f.name == name, orElse: () => luz);

  /// The frame a rank opens.
  static AvatarFrame of(Rank r) => values.firstWhere((f) => f.rank == r);
}
