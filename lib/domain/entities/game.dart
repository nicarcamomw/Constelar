/// Where a game stands in the Controller's library.
///
/// The order is the order the filters show. [completo] (100 %) is a kind of
/// finished: it counts as a star too.
enum GameStatus {
  jugando,
  terminado,
  completo,
  pendiente,
  abandonado;

  /// Finished games are stars in the sky.
  bool get isStar => this == terminado || this == completo;

  String get label => switch (this) {
        jugando => 'Jugando',
        terminado => 'Terminado',
        completo => '100 %',
        pendiente => 'Pendiente',
        abandonado => 'Abandonado',
      };

  /// The plural used on filter chips.
  String get plural => switch (this) {
        jugando => 'Jugando',
        terminado => 'Terminados',
        completo => '100 %',
        pendiente => 'Pendientes',
        abandonado => 'Abandonados',
      };

  /// How it reads in Constelar's own words.
  String get lore => switch (this) {
        jugando => 'Generando Seron',
        terminado => 'Una estrella en tu cielo',
        completo => 'Una estrella que brilla entera',
        pendiente => 'Seron sin cosechar',
        abandonado => 'Un mundo apagado',
      };
}

/// A game in the library: one world of Asobi.
class Game {
  const Game({
    required this.id,
    required this.title,
    required this.status,
    required this.addedAt,
    required this.updatedAt,
    this.genres = const [],
    this.platform,
    this.hours = 0,
    this.progress = 0,
    this.rating,
    this.notes,
    this.coverUrl,
    this.igdbId,
    this.finishedAt,
  });

  final String id;
  final String title;
  final GameStatus status;
  final List<String> genres;
  final String? platform;

  /// Hours played.
  final double hours;

  /// 0..100: how far along (the player's own estimate).
  final int progress;

  /// 1..5 stars, or null if not rated.
  final int? rating;
  final String? notes;

  /// From IGDB (Fase 2); null for games added by hand.
  final String? coverUrl;
  final int? igdbId;

  final DateTime addedAt;
  final DateTime updatedAt;

  /// When it became a star (finished or 100 %).
  final DateTime? finishedAt;

  static const _keep = Object();

  Game copyWith({
    String? title,
    GameStatus? status,
    List<String>? genres,
    Object? platform = _keep,
    double? hours,
    int? progress,
    Object? rating = _keep,
    Object? notes = _keep,
    Object? coverUrl = _keep,
    Object? igdbId = _keep,
    DateTime? updatedAt,
    Object? finishedAt = _keep,
  }) =>
      Game(
        id: id,
        title: title ?? this.title,
        status: status ?? this.status,
        genres: genres ?? this.genres,
        platform: identical(platform, _keep) ? this.platform : platform as String?,
        hours: hours ?? this.hours,
        progress: progress ?? this.progress,
        rating: identical(rating, _keep) ? this.rating : rating as int?,
        notes: identical(notes, _keep) ? this.notes : notes as String?,
        coverUrl: identical(coverUrl, _keep) ? this.coverUrl : coverUrl as String?,
        igdbId: identical(igdbId, _keep) ? this.igdbId : igdbId as int?,
        addedAt: addedAt,
        updatedAt: updatedAt ?? this.updatedAt,
        finishedAt: identical(finishedAt, _keep) ? this.finishedAt : finishedAt as DateTime?,
      );

  /// Moves the game to [next], keeping the dates honest: becoming a star
  /// stamps [finishedAt] (once), leaving the sky clears it, and 100 % means
  /// the progress is full.
  Game withStatus(GameStatus next, DateTime now) {
    if (next == status) return this;
    return copyWith(
      status: next,
      updatedAt: now,
      finishedAt: next.isStar ? (finishedAt ?? now) : null,
      progress: next == GameStatus.completo ? 100 : null,
    );
  }

  /// Two letters for a cover stand-in: "Hollow Knight" → "HK".
  String get initials {
    final words = title.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first.characters2.toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  @override
  bool operator ==(Object other) =>
      other is Game &&
      other.id == id &&
      other.title == title &&
      other.status == status &&
      _listEq(other.genres, genres) &&
      other.platform == platform &&
      other.hours == hours &&
      other.progress == progress &&
      other.rating == rating &&
      other.notes == notes &&
      other.coverUrl == coverUrl &&
      other.igdbId == igdbId &&
      other.addedAt == addedAt &&
      other.updatedAt == updatedAt &&
      other.finishedAt == finishedAt;

  @override
  int get hashCode => Object.hash(id, title, status, Object.hashAll(genres), platform, hours, progress, rating,
      notes, coverUrl, igdbId, addedAt, updatedAt, finishedAt);
}

bool _listEq(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

extension on String {
  /// Up to two leading characters.
  String get characters2 => length <= 2 ? this : substring(0, 2);
}
