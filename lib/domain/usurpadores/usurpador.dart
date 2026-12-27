import 'requirement.dart';

/// Rarity tiers, as in Tsuki: R, SR, SSR, UL and, above all, the gods.
enum Rarity {
  r('R'),
  sr('SR'),
  ssr('SSR'),
  ul('UL'),
  dios('DIOS');

  const Rarity(this.label);

  /// The tier's code, as Tsuki wrote it.
  final String label;
}

/// One chapter of a Usurpador's story.
class StoryChapter {
  const StoryChapter(this.title, this.paragraphs, {this.after, this.afterSunny})
    : assert(after == null || afterSunny == null);
  final String title;
  final List<String> paragraphs;

  /// The chapter of the Crónica (1-based) that has to be lit before this one
  /// can be read. A Usurpador's last chapter tells what the war owes them,
  /// and it would spoil it otherwise. Null: readable once they're earned.
  final int? after;

  /// The same, of the Crónica de Sunny: the chapter of the white wall that
  /// opens it (those of Sunny have one about their house).
  final int? afterSunny;
}

/// A Usurpador: a Controller who gathered enough Seron to transcend. They
/// are the trophies of Constelar: earning one reveals them whole, and their
/// story can be read.
class Usurpador {
  const Usurpador({
    required this.id,
    required this.kanji,
    required this.name,
    required this.epithet,
    required this.rarity,
    this.story = const [],
    required this.requirements,
    required this.hint,
    this.hasPortrait = false,
  });

  final String id;
  final String kanji;
  final String name;

  /// How the clans call them: "El que cayó en la luna".
  final String epithet;
  final Rarity rarity;
  final List<StoryChapter> story;

  /// What earning them asks for; all at once. Once earned, they stay.
  final List<Requirement> requirements;

  /// What a locked Usurpador lets you guess.
  final String hint;

  /// Whether their face is cut for avatars.
  final bool hasPortrait;

  /// Full body, 750×1000, transparent.
  String get art => 'assets/usurpadores/$id.webp';

  /// The head, square (320×320) and centred, for the round avatar; cut by
  /// tool/usurpador_avatars.py. Falls back to the full body.
  String get avatar =>
      hasPortrait ? 'assets/usurpadores/${id}_avatar.webp' : art;

  bool isEarnable(ControllerProgress p) =>
      requirements.every((r) => r.isMet(p));

  /// 0..1: the average of every requirement's progress.
  double progress(ControllerProgress p) => requirements.isEmpty
      ? 1
      : requirements.fold(0.0, (sum, r) => sum + r.progress(p)) /
            requirements.length;
}
