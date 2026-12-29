import '../catalog/platform_family.dart';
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
    this.genres = const {},
    this.families = const {},
    this.maxHours,
  });

  /// The most still ahead that can be asked for, in hours.
  static const lengths = [5, 10, 20, 40];

  /// null shows every game.
  final GameStatus? status;
  final String search;
  final LibrarySort sort;

  /// Only the worlds the Controller has (bought); it adds to [status].
  final bool ownedOnly;

  /// Genres of the catalog: a world with any of them shows; none shows all.
  final Set<String> genres;

  /// Consoles: a world played on any of them shows; none shows all.
  final Set<PlatformFamily> families;

  /// Only what has this many hours or fewer still ahead, by IGDB's times.
  /// One whose time nobody reported can't be said to fit: it stays out.
  final int? maxHours;

  /// How many filters are on: not the status, the words nor the order.
  int get narrowing =>
      (ownedOnly ? 1 : 0) +
      genres.length +
      families.length +
      (maxHours == null ? 0 : 1);

  /// The filters that are on, as something to compare: the same ones, the
  /// same id (not the status, the words nor the order).
  String get filtersId => [
    ownedOnly,
    maxHours,
    ...genres,
    for (final f in families) f.name,
  ].join('|');

  /// Whether it needs to know how long each world takes.
  bool get needsTimes => sort == LibrarySort.corto || maxHours != null;

  /// Every filter and the order off: the status and the words stay.
  LibraryQuery get cleared => LibraryQuery(status: status, search: search);

  bool _fits(Game g, Map<int, TimeToBeat> times) {
    final most = maxHours;
    if (most == null) return true;
    final left = storyLeft(g, times[g.igdbId]);
    return left != null && left <= most;
  }

  LibraryQuery copyWith({
    Object? status = _keep,
    String? search,
    LibrarySort? sort,
    bool? ownedOnly,
    Set<String>? genres,
    Set<PlatformFamily>? families,
    Object? maxHours = _keep,
  }) => LibraryQuery(
    status: identical(status, _keep) ? this.status : status as GameStatus?,
    search: search ?? this.search,
    sort: sort ?? this.sort,
    ownedOnly: ownedOnly ?? this.ownedOnly,
    genres: genres ?? this.genres,
    families: families ?? this.families,
    maxHours: identical(maxHours, _keep) ? this.maxHours : maxHours as int?,
  );

  static const _keep = Object();

  /// [times]: each world's time by IGDB id, for [LibrarySort.corto] and
  /// [maxHours].
  List<Game> apply(List<Game> games, {Map<int, TimeToBeat> times = const {}}) {
    final needle = normalize(search);
    final out = [
      for (final g in games)
        if ((status == null || g.status == status) &&
            (!ownedOnly || g.owned) &&
            (genres.isEmpty || g.genres.any(genres.contains)) &&
            (families.isEmpty ||
                families.contains(PlatformFamily.of(g.platform ?? ''))) &&
            _fits(g, times) &&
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
    // Searched, and in no order of their own: the title that fits the words
    // best comes first.
    final fit = needle.isEmpty || sort != LibrarySort.recientes
        ? const <Game, int>{}
        : (Map<Game, int>.identity()..addAll({
            for (final g in out) g: fuzzyFit(search, [g.title]),
          }));
    out.sort(switch (sort) {
      LibrarySort.recientes => (a, b) {
        final c = (fit[b] ?? 0).compareTo(fit[a] ?? 0);
        return c != 0 ? c : b.updatedAt.compareTo(a.updatedAt);
      },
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
