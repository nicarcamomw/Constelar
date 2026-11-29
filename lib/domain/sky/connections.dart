import '../entities/game.dart';
import '../logic/library_query.dart' show normalize;

/// A world linked to another by the genres they share.
class Connection {
  const Connection(this.game, this.shared);

  final Game game;

  /// The genres in common, in this world's spelling.
  final List<String> shared;
}

/// The worlds of the library linked to [center]: those sharing at least one
/// genre, closest first (more genres in common, then stars, then the most
/// hours). At most [max].
List<Connection> connectionsOf(Game center, Iterable<Game> library, {int max = 12}) {
  final mine = {for (final g in center.genres) normalize(g)};
  if (mine.isEmpty) return const [];
  final found = [
    for (final g in library)
      if (g.id != center.id)
        if (g.genres.where((x) => mine.contains(normalize(x))).toList() case final shared when shared.isNotEmpty)
          Connection(g, shared),
  ];
  int rank(Game g) => g.status.isStar ? 0 : (g.status == GameStatus.jugando ? 1 : 2);
  found.sort((a, b) {
    var c = b.shared.length.compareTo(a.shared.length);
    if (c != 0) return c;
    c = rank(a.game).compareTo(rank(b.game));
    if (c != 0) return c;
    c = b.game.hours.compareTo(a.game.hours);
    return c != 0 ? c : a.game.title.compareTo(b.game.title);
  });
  return found.take(max).toList();
}
