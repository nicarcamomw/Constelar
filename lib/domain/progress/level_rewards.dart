/// What a level gives along the long road to Nv. 1000, besides itself.
///
/// - Every 10 levels a star is set around the avatar's ring: nine fit in a
///   hundred (Nv. 10…90), and at each hundred they melt into the ring.
/// - Every 100 levels the ring itself deepens a step ([ringTier], 0–10).
abstract final class LevelRewards {
  /// The stars a hundred holds before they melt into the ring.
  static const maxStars = 9;

  /// Stars set around the ring at [level] (0–9).
  static int stars(int level) => (level ~/ 10) % 10;

  /// How deep the ring is at [level]: one step per hundred (0–10).
  static int ringTier(int level) => (level ~/ 100).clamp(0, 10);

  /// What rising from [from] to [to] earned, the greatest first: a deeper
  /// ring, else a new star, else nothing.
  static LevelGift? giftBetween(int from, int to) {
    if (to <= from) return null;
    if (ringTier(to) > ringTier(from)) return LevelGift.ring;
    if (to ~/ 10 > from ~/ 10) return LevelGift.star;
    return null;
  }
}

/// Something a level-up brought.
enum LevelGift { star, ring }
