/// A Bóveda: a room where time stands still, to keep and look at a few
/// worlds (the Controller's own collections). A world can be in many.
class Boveda {
  const Boveda({
    required this.id,
    required this.name,
    this.gameIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;

  /// The worlds inside, in the order they came in.
  final List<String> gameIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool holds(String gameId) => gameIds.contains(gameId);

  Boveda copyWith({String? name, List<String>? gameIds, DateTime? updatedAt}) =>
      Boveda(
        id: id,
        name: name ?? this.name,
        gameIds: gameIds ?? this.gameIds,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
