import '../ambiente/ambiente.dart';

/// A Bóveda: a room where time stands still, to keep and look at a few
/// worlds (the Controller's own collections). A world can be in many. It
/// belongs to Tsuki or to Sunny: of games, or of movies and series, never
/// both.
class Boveda {
  const Boveda({
    required this.id,
    required this.name,
    this.gameIds = const [],
    this.isPublic = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;

  /// What a Bóveda of Sunny's id starts with. Said by the id (as with the
  /// Travesías): nothing to migrate, and a version of the app from before
  /// keeps it as it is. Tsuki's start with the time they were made at,
  /// which won't read "sunny" for decades. Never change it: it's kept.
  static const sunnyPrefix = 'sunny';

  bool get isSunny => id.startsWith(sunnyPrefix);
  Ambiente get ambiente => isSunny ? Ambiente.sunny : Ambiente.tsuki;

  /// The worlds inside, in the order they came in: games' ids, or movies'
  /// and series' in one of Sunny.
  final List<String> gameIds;

  /// Only the Controller sees it (as it's made) until they open it to
  /// anyone.
  final bool isPublic;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool holds(String gameId) => gameIds.contains(gameId);

  Boveda copyWith({
    String? name,
    List<String>? gameIds,
    bool? isPublic,
    DateTime? updatedAt,
  }) => Boveda(
    id: id,
    name: name ?? this.name,
    gameIds: gameIds ?? this.gameIds,
    isPublic: isPublic ?? this.isPublic,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// Someone's public Bóveda, as anyone sees it: no library behind it, only
/// what the owner chose to show.
class PublicBoveda {
  const PublicBoveda({
    required this.id,
    required this.name,
    required this.count,
    required this.worlds,
    required this.updatedAt,
    this.ambiente = Ambiente.tsuki,
    this.ownerName,
    this.ownerAvatar,
  });

  final String id;
  final String name;
  final int count;
  final List<PublicWorld> worlds;
  final DateTime updatedAt;

  /// What it's of: games, or movies and series.
  final Ambiente ambiente;
  final String? ownerName;

  /// The owner's avatar: a Usurpador's id.
  final String? ownerAvatar;

  static PublicBoveda? fromDoc(String id, Map<String, Object?> d) {
    final name = d['name'];
    final updated = d['updatedAt'];
    if (name is! String || updated is! num) return null;
    final worlds = [
      for (final w in (d['games'] as List? ?? const []))
        if (w is Map && w['title'] is String)
          PublicWorld(
            title: w['title'] as String,
            coverUrl: w['coverUrl'] as String?,
            igdbId: (w['igdbId'] as num?)?.toInt(),
            tmdbId: (w['tmdbId'] as num?)?.toInt(),
            isSeries: w['series'] == true,
          ),
    ];
    return PublicBoveda(
      id: id,
      name: name,
      count: (d['count'] as num?)?.toInt() ?? worlds.length,
      worlds: worlds,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updated.toInt()),
      ambiente: Ambiente.byName(switch (d['ambiente']) {
        final String a => a,
        _ => null,
      }),
      ownerName: d['ownerName'] as String?,
      ownerAvatar: d['ownerAvatar'] as String?,
    );
  }
}

/// A world inside a public Bóveda.
class PublicWorld {
  const PublicWorld({
    required this.title,
    this.coverUrl,
    this.igdbId,
    this.tmdbId,
    this.isSeries = false,
  });
  final String title;
  final String? coverUrl;
  final int? igdbId;

  /// A movie's or a series' in TMDB, in a Bóveda of Sunny.
  final int? tmdbId;
  final bool isSeries;
}
