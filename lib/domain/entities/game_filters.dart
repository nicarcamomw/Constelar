import '../catalog/platform_family.dart';
import '../logic/festivity.dart';
import 'game_result.dart';

/// When a game came out, as Buscar's filter offers it.
enum GameEra {
  upcoming('upcoming'),
  y2020s('2020s'),
  y2010s('2010s'),
  y2000s('2000s'),
  y1990s('1990s'),
  classic('classic');

  const GameEra(this.wire);

  /// How the backend calls it.
  final String wire;

  /// Whether a game from [year] fits ([now] tells what's still to come).
  bool holds(int? year, int now) => switch (this) {
    upcoming => year != null && year > now,
    y2020s => year != null && year >= 2020 && year < 2030,
    y2010s => year != null && year >= 2010 && year < 2020,
    y2000s => year != null && year >= 2000 && year < 2010,
    y1990s => year != null && year >= 1990 && year < 2000,
    classic => year != null && year < 1990,
  };
}

/// In what order Buscar shows what it finds.
enum GameSort { relevance, popular, rating, newest }

/// Buscar's filters: consoles, a genre, an era, a festivity, an order. Empty filters
/// and no words show what shines this year.
class GameFilters {
  const GameFilters({
    this.families = const {},
    this.genre,
    this.era,
    this.festivity,
    this.short = false,
    this.sort,
  });

  /// The console families that can be filtered by (Steam Deck plays PC's).
  static const filterable = [
    PlatformFamily.playstation,
    PlatformFamily.xbox,
    PlatformFamily.nintendo,
    PlatformFamily.pc,
    PlatformFamily.mobile,
    PlatformFamily.retro,
  ];

  final Set<PlatformFamily> families;

  /// One of the catalog's genres.
  final String? genre;
  final GameEra? era;

  /// What belongs to a time of the year (Christmas, Halloween).
  final Festivity? festivity;

  /// Only worlds whose story is over in an evening: up to [shortHours]
  /// (SHORT_HOURS in functions/src/browse.ts). Explorar's row for tonight
  /// asks it.
  final bool short;
  static const shortHours = 5;

  /// Null: relevance with words, the most played without.
  final GameSort? sort;

  bool get isEmpty =>
      families.isEmpty &&
      genre == null &&
      era == null &&
      festivity == null &&
      !short &&
      sort == null;

  /// How many filters are on.
  int get count =>
      (families.isEmpty ? 0 : 1) +
      (genre == null ? 0 : 1) +
      (era == null ? 0 : 1) +
      (festivity == null ? 0 : 1) +
      (short ? 1 : 0) +
      (sort == null ? 0 : 1);

  GameFilters copyWith({
    Set<PlatformFamily>? families,
    String? genre,
    bool clearGenre = false,
    GameEra? era,
    bool clearEra = false,
    Festivity? festivity,
    bool clearFestivity = false,
    bool? short,
    GameSort? sort,
    bool clearSort = false,
  }) => GameFilters(
    families: families ?? this.families,
    genre: clearGenre ? null : (genre ?? this.genre),
    era: clearEra ? null : (era ?? this.era),
    festivity: clearFestivity ? null : (festivity ?? this.festivity),
    short: short ?? this.short,
    sort: clearSort ? null : (sort ?? this.sort),
  );

  /// The backend's parameters.
  Map<String, String> toQuery() => {
    if (families.isNotEmpty)
      'platforms': [
        for (final f in filterable)
          if (families.contains(f)) f.name,
      ].join(','),
    'genre': ?genre,
    if (era != null) 'era': era!.wire,
    if (festivity != null) 'occasion': festivity!.wire,
    if (short) 'length': 'short',
    if (sort != null) 'sort': sort!.name,
  };

  /// Whether [r] passes, judged on the phone (for backends that can't
  /// filter, and the demo catalog). Nothing in a result says what time of
  /// the year it's for: with a festivity asked, none passes here.
  bool admits(GameResult r, {required int nowYear}) {
    if (festivity != null) return false;
    if (short && (r.timeToBeat?.main ?? 999) > shortHours) return false;
    if (families.isNotEmpty &&
        !PlatformFamily.ofAll(r.platforms).any(families.contains)) {
      return false;
    }
    if (genre != null && !r.genres.contains(genre)) return false;
    if (era != null && !era!.holds(r.year, nowYear)) return false;
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is GameFilters &&
      other.genre == genre &&
      other.era == era &&
      other.festivity == festivity &&
      other.short == short &&
      other.sort == sort &&
      other.families.length == families.length &&
      other.families.containsAll(families);

  @override
  int get hashCode => Object.hash(
    genre,
    era,
    festivity,
    short,
    sort,
    Object.hashAllUnordered(families),
  );
}

/// What Buscar shows: words and filters.
typedef GameFeed = ({String query, GameFilters filters});

/// One page of a search or exploration; [next] is where the next starts.
class GamePage {
  const GamePage(this.results, {this.next, this.corrected, this.soon = false});
  final List<GameResult> results;
  final int? next;

  /// The words were mistyped: what the backend searched instead.
  final String? corrected;

  /// The backend was still waking up and answered with less than it knows:
  /// asked again soon, it does better.
  final bool soon;
}
