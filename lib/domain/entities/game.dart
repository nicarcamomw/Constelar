import 'camino.dart';
import 'capsule.dart';
import 'game_guide.dart' show Hallados, LogrosGot;
import 'rango.dart';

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
    this.owned = false,
    this.capsule,
    this.camino,
    this.rango,
    this.logros = const {},
    this.hallados = const {},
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

  /// 0.5..5 in halves, or null if not rated.
  final double? rating;
  final String? notes;

  /// From IGDB (Fase 2); null for games added by hand.
  final String? coverUrl;
  final int? igdbId;

  final DateTime addedAt;
  final DateTime updatedAt;

  /// When it became a star (finished or 100 %).
  final DateTime? finishedAt;

  /// The Controller has it: bought, or theirs some other way.
  final bool owned;

  /// What was expected of it, sealed until it's finished.
  final Capsule? capsule;

  /// The stops reached on its way; null if none was written down.
  final Camino? camino;

  /// How it's been going, in a world with no end: its rank or its seasons;
  /// null if none was written down.
  final Rango? rango;

  /// The achievements got, each with its day (the guide's ids).
  final Map<String, DateTime> logros;

  /// How many of each thing to find in it are theirs (the guide's ids).
  final Map<String, int> hallados;

  static const _keep = Object();

  /// With no end to get to (it's told by its rank or its seasons), and no
  /// progress written down: nothing to be far along of.
  bool get endless =>
      progress == 0 &&
      camino == null &&
      (rango != null || rangoKindOf(igdbId: igdbId, genres: genres) != null);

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
    bool? owned,
    Object? capsule = _keep,
    Object? camino = _keep,
    Object? rango = _keep,
    Map<String, DateTime>? logros,
    Map<String, int>? hallados,
  }) => Game(
    id: id,
    title: title ?? this.title,
    status: status ?? this.status,
    genres: genres ?? this.genres,
    platform: identical(platform, _keep) ? this.platform : platform as String?,
    hours: hours ?? this.hours,
    progress: progress ?? this.progress,
    rating: identical(rating, _keep)
        ? this.rating
        : (rating as num?)?.toDouble(),
    notes: identical(notes, _keep) ? this.notes : notes as String?,
    coverUrl: identical(coverUrl, _keep) ? this.coverUrl : coverUrl as String?,
    igdbId: identical(igdbId, _keep) ? this.igdbId : igdbId as int?,
    addedAt: addedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    finishedAt: identical(finishedAt, _keep)
        ? this.finishedAt
        : finishedAt as DateTime?,
    owned: owned ?? this.owned,
    capsule: identical(capsule, _keep) ? this.capsule : capsule as Capsule?,
    camino: identical(camino, _keep) ? this.camino : camino as Camino?,
    rango: identical(rango, _keep) ? this.rango : rango as Rango?,
    logros: logros ?? this.logros,
    hallados: hallados ?? this.hallados,
  );

  /// Moves the game to [next], keeping the dates honest: becoming a star
  /// stamps [finishedAt] (once), leaving the sky clears it, and 100 % means
  /// the progress is full. Out of 100 %, that full progress goes with it
  /// (0: none given, the hours tell); one set by hand stays.
  Game withStatus(GameStatus next, DateTime now) {
    if (next == status) return this;
    return copyWith(
      status: next,
      updatedAt: now,
      finishedAt: next.isStar ? (finishedAt ?? now) : null,
      progress: next == GameStatus.completo
          ? 100
          : status == GameStatus.completo && progress >= 100
          ? 0
          : null,
    );
  }

  /// This world with its way as [next], and its progress along with it: it
  /// goes up as stops are reached, and back with one taken out. One set
  /// further on by hand stays, and a finished world's too.
  Game walked(Camino? next) {
    final was = camino?.percent, now = next?.percent;
    final follows =
        !status.isStar && now != null && (progress == was || progress < now);
    return copyWith(camino: next, progress: follows ? now : null);
  }

  /// This world with the achievement [id] got [at] that day, or (null) not
  /// got after all.
  Game withLogro(String id, DateTime? at) => copyWith(
    logros: {
      for (final e in logros.entries)
        if (e.key != id) e.key: e.value,
      if (at != null)
        // The cloud's precision, so it reads back the same.
        id: DateTime.fromMillisecondsSinceEpoch(at.millisecondsSinceEpoch),
    },
  );

  /// This world with [count] of the find [id].
  Game withHallado(String id, int count) => copyWith(
    hallados: {
      for (final e in hallados.entries)
        if (e.key != id) e.key: e.value,
      if (count > 0) id: count,
    },
  );

  /// This world with the move from [before] to [moved] taken back: only
  /// what that move changed, and only where it still stands. What was done
  /// since (its hours, its note) stays.
  Game takenBack(Game before, Game moved) => status != moved.status
      ? this
      : copyWith(
          status: before.status,
          finishedAt: before.finishedAt,
          progress: progress == moved.progress ? before.progress : null,
        );

  /// Two letters for a cover stand-in: "Hollow Knight" → "HK".
  String get initials {
    final words = title
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first.leading(2).toUpperCase();
    return (words[0].leading(1) + words[1].leading(1)).toUpperCase();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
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
          other.finishedAt == finishedAt &&
          other.owned == owned &&
          other.capsule == capsule &&
          other.camino == camino &&
          other.rango == rango &&
          LogrosGot.same(other.logros, logros) &&
          Hallados.same(other.hallados, hallados);

  @override
  int get hashCode => Object.hash(
    id,
    title,
    status,
    Object.hashAll(genres),
    platform,
    hours,
    progress,
    rating,
    notes,
    coverUrl,
    igdbId,
    addedAt,
    updatedAt,
    finishedAt,
    owned,
    capsule,
    camino,
    Object.hash(rango, logros.length, hallados.length),
  );
}

bool _listEq(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

extension LeadingCharacters on String {
  /// Up to its first [n] characters, an emoji never cut in half.
  String leading(int n) => String.fromCharCodes(runes.take(n));
}
