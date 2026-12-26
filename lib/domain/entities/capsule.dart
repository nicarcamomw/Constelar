import 'game.dart' show LeadingCharacters;

/// A time capsule: what the Controller expects of a world or a work before
/// living it. Sealed until it's finished, and theirs to read then.
class Capsule {
  const Capsule._(this.text, this.at);

  /// [text] sealed on [at]; null when there's nothing to seal.
  static Capsule? seal(String? text, DateTime at) {
    final t = text?.trim() ?? '';
    if (t.isEmpty) return null;
    return Capsule._(
      t.leading(maxText),
      // The cloud's precision, so it reads back the same.
      DateTime.fromMillisecondsSinceEpoch(at.millisecondsSinceEpoch),
    );
  }

  /// What [toMap] wrote; null for anything else.
  static Capsule? of(Object? raw) => switch (raw) {
    {'text': final String text, 'at': final num at} => seal(
      text,
      DateTime.fromMillisecondsSinceEpoch(at.toInt()),
    ),
    _ => null,
  };

  /// The most letters it holds.
  static const maxText = 500;

  final String text;
  final DateTime at;

  Map<String, Object?> toMap() => {
    'text': text,
    'at': at.millisecondsSinceEpoch,
  };

  @override
  bool operator ==(Object other) =>
      other is Capsule && other.text == text && other.at == at;

  @override
  int get hashCode => Object.hash(text, at);
}
