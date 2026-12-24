import 'fuzzy.dart';
import 'time_left.dart';
import '../entities/game.dart';
import '../entities/game_result.dart';

/// [corto]: the shortest still ahead first, by IGDB's times.
enum LibrarySort { recientes, titulo, horas, nota, corto }

/// What the library is showing: a status (or all), a search, an order.
class LibraryQuery {
  const LibraryQuery({
    this.status,
    this.search = '',
    this.sort = LibrarySort.recientes,
    this.ownedOnly = false,
  });

  /// null shows every game.
  final GameStatus? status;
  final String search;
  final LibrarySort sort;

  /// Only the worlds the Controller has (bought); it adds to [status].
  final bool ownedOnly;

  LibraryQuery copyWith({
    Object? status = _keep,
    String? search,
    LibrarySort? sort,
    bool? ownedOnly,
  }) => LibraryQuery(
    status: identical(status, _keep) ? this.status : status as GameStatus?,
    search: search ?? this.search,
    sort: sort ?? this.sort,
    ownedOnly: ownedOnly ?? this.ownedOnly,
  );

  static const _keep = Object();

  /// [times]: each world's time by IGDB id, for [LibrarySort.corto].
  List<Game> apply(List<Game> games, {Map<int, TimeToBeat> times = const {}}) {
    final needle = normalize(search);
    final out = [
      for (final g in games)
        if ((status == null || g.status == status) &&
            (!ownedOnly || g.owned) &&
            (needle.isEmpty ||
                normalize(g.title).contains(needle) ||
                g.genres.any((x) => normalize(x).contains(needle)) ||
                normalize(g.platform ?? '').contains(needle) ||
                // Mistyped: "holow nite" still finds Hollow Knight.
                fuzzyMatches(search, g.title)))
          g,
    ];
    int byTitle(Game a, Game b) =>
        normalize(a.title).compareTo(normalize(b.title));
    out.sort(switch (sort) {
      LibrarySort.recientes => (a, b) => b.updatedAt.compareTo(a.updatedAt),
      LibrarySort.titulo => byTitle,
      LibrarySort.horas => (a, b) {
        final c = b.hours.compareTo(a.hours);
        return c != 0 ? c : byTitle(a, b);
      },
      LibrarySort.nota => (a, b) {
        final c = (b.rating ?? 0).compareTo(a.rating ?? 0);
        return c != 0 ? c : byTitle(a, b);
      },
      // Unknown times last.
      LibrarySort.corto => (a, b) {
        final x = storyLeft(a, times[a.igdbId]);
        final y = storyLeft(b, times[b.igdbId]);
        if (x == null || y == null) {
          return x == y ? byTitle(a, b) : (x == null ? 1 : -1);
        }
        final c = x.compareTo(y);
        return c != 0 ? c : byTitle(a, b);
      },
    });
    return out;
  }
}

/// Lowercase, without accents: "Pokémon" matches "pokemon".
///
/// Remembered: a library sorted by title asks for the same titles on every
/// comparison, and a search on every letter typed. Forgotten all at once
/// when it grows past a library.
String normalize(String s) {
  final known = _normalized[s];
  if (known != null) return known;
  if (_normalized.length >= 8000) _normalized.clear();
  return _normalized[s] = _normalize(s);
}

final _normalized = <String, String>{};

// The long vowels of romanized Japanese too: "okami" finds "Ōkami".
const _from = 'áàäâãåāéèëêēíìïîīóòöôõøōúùüûūñçý';
const _to = 'aaaaaaaeeeeeiiiiiooooooouuuuuncy';

String _normalize(String s) {
  final lower = s.toLowerCase().trim();
  // Most titles have no accent: the lowercase is already it.
  List<int>? units;
  for (var i = 0; i < lower.length; i++) {
    if (lower.codeUnitAt(i) < 0xC0) continue;
    final at = _from.indexOf(lower[i]);
    if (at < 0) continue;
    (units ??= List.of(lower.codeUnits))[i] = _to.codeUnitAt(at);
  }
  return units == null ? lower : String.fromCharCodes(units);
}

/// Counts for the filters and the home screen.
class LibraryStats {
  const LibraryStats(this.byStatus, this.totalHours, [this.owned = 0]);

  factory LibraryStats.of(List<Game> games) {
    final counts = {for (final s in GameStatus.values) s: 0};
    var hours = 0.0;
    var owned = 0;
    for (final g in games) {
      counts[g.status] = counts[g.status]! + 1;
      hours += g.hours;
      if (g.owned) owned++;
    }
    return LibraryStats(counts, hours, owned);
  }

  final Map<GameStatus, int> byStatus;
  final double totalHours;

  /// How many the Controller has (bought).
  final int owned;

  int get total => byStatus.values.fold(0, (a, b) => a + b);
  int count(GameStatus s) => byStatus[s] ?? 0;

  /// Finished games, 100 % included: the stars in the sky.
  int get stars => count(GameStatus.terminado) + count(GameStatus.completo);
}
