/// Rarity tiers, as in Tsuki: R, SR, SSR, UL and, above all, the gods.
enum MaskRarity {
  r('R'),
  sr('SR'),
  ssr('SSR'),
  ul('UL'),
  dios('DIOS');

  const MaskRarity(this.label);
  final String label;
}

/// A Usurpador: a Controller who gathered enough Seron to transcend. Each
/// mask the player earns is one of them.
class Mask {
  const Mask({
    required this.id,
    required this.kanji,
    required this.name,
    required this.epithet,
    required this.rarity,
    required this.lore,
    required this.seron,
    required this.hint,
  });

  final String id;
  final String kanji;
  final String name;

  /// How the clans call it: "El que cayó en la luna".
  final String epithet;
  final MaskRarity rarity;

  /// Its story, one paragraph per entry.
  final List<String> lore;

  /// Seron needed to earn it. PROVISIONAL: Fase 3 brings the full set of
  /// unlock conditions (finishing, 100 %, genres, streaks, Travesías).
  final int seron;

  /// What a locked mask lets you guess.
  final String hint;

  String get asset => 'assets/masks/$id.png';

  bool unlockedAt(int seronTotal) => seronTotal >= seron;
}
