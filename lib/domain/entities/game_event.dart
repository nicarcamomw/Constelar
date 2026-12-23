import 'game.dart';

/// What happened to a world. Stored by index: only add to the end.
enum GameEventKind {
  /// It entered the library, with [GameEvent.status].
  added,

  /// Its status changed to [GameEvent.status].
  status,

  /// The Controller wrote a review: [GameEvent.text], maybe a
  /// [GameEvent.rating], while the world was [GameEvent.status].
  review,

  /// It was lit for a while: [GameEvent.hours] went to its hours.
  session,
}

/// One line of a world's journal: its history and its reviews.
class GameEvent {
  const GameEvent({
    this.id,
    required this.gameId,
    required this.kind,
    required this.at,
    this.status,
    this.rating,
    this.text,
    this.editedAt,
  });

  /// Assigned by storage; null until saved.
  final int? id;
  final String gameId;
  final GameEventKind kind;
  final DateTime at;
  final GameStatus? status;

  /// 1..5, reviews only.
  final double? rating;

  /// The review itself.
  final String? text;

  /// When a review was last rewritten; null if it never was. Between two
  /// phones' versions, the last rewritten is the one that stays.
  final DateTime? editedAt;

  bool get isReview => kind == GameEventKind.review;

  /// A session's hours, kept in [text] ("1.5"); null for anything else.
  double? get hours =>
      kind == GameEventKind.session ? double.tryParse(text ?? '') : null;

  GameEvent copyWith({
    int? id,
    double? rating,
    String? text,
    DateTime? editedAt,
    bool clearRating = false,
  }) => GameEvent(
    id: id ?? this.id,
    gameId: gameId,
    kind: kind,
    at: at,
    status: status,
    rating: clearRating ? null : rating ?? this.rating,
    text: text ?? this.text,
    editedAt: editedAt ?? this.editedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is GameEvent &&
      other.id == id &&
      other.gameId == gameId &&
      other.kind == kind &&
      other.at == at &&
      other.status == status &&
      other.rating == rating &&
      other.text == text &&
      other.editedAt == editedAt;

  @override
  int get hashCode =>
      Object.hash(id, gameId, kind, at, status, rating, text, editedAt);
}
