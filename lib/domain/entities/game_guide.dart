import '../catalog/platform_family.dart';
import 'camino.dart';

/// What an achievement is made of, the rarest first.
enum LogroTier {
  platino('p'),
  oro('g'),
  plata('s'),
  bronce('b');

  const LogroTier(this.wire);
  final String wire;
}

/// An achievement of a game.
class Logro {
  const Logro({
    required this.id,
    required this.name,
    required this.what,
    this.tier,
    this.story = false,
    this.missable = false,
    this.stop,
    this.expansion,
    this.rarity,
  });

  /// The same one, whatever the language: what's kept as got.
  final String id;

  /// Its official name, and what it asks for.
  final String name, what;
  final LogroTier? tier;

  /// The story gives it: telling it tells what comes.
  final bool story;

  /// It can be missed in one go.
  final bool missable;

  /// The number of the stop that gives it, from 1, if it's known.
  final int? stop;

  /// The expansion it's from; null for the game's own.
  final String? expansion;

  /// How many of its players have it, from 0 to 100, if it's told.
  final double? rarity;

  /// The same one where there are no metals.
  Logro get plain => tier == null
      ? this
      : Logro(
          id: id,
          name: name,
          what: what,
          story: story,
          missable: missable,
          stop: stop,
          expansion: expansion,
          rarity: rarity,
        );

  static Logro? of(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'], name = raw['n'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
      return null;
    }
    return Logro(
      id: id,
      name: name,
      what: raw['d'] is String ? raw['d'] as String : '',
      tier: LogroTier.values.where((t) => t.wire == raw['t']).firstOrNull,
      story: raw['s'] == 1,
      missable: raw['m'] == 1,
      stop: (raw['at'] as num?)?.toInt(),
      expansion: raw['x'] as String?,
      rarity: (raw['r'] as num?)?.toDouble(),
    );
  }

  /// Whether a Controller at the stop number [at] (null: nobody knows) hasn't
  /// reached it: it stays under a veil.
  bool veiledAt(int? at, {required bool whole}) =>
      story && !whole && (stop == null || at == null || at <= stop!);
}

/// A ready-made way through a game: the names of its stops, in order.
class GuideWay {
  const GuideWay({
    required this.id,
    required this.stops,
    this.name,
    this.told = const [],
  });

  final String id;

  /// Whose it is, in a game with more than one ("Leon", "Claire").
  final String? name;

  /// '' for one with only its number.
  final List<String> stops;

  /// Each one's name in the Controller's language.
  final List<String> told;

  int get length => stops.length;

  /// The official name of the stop number [n], from 1.
  String? nameOf(int n) => n < 1 || n > length || stops[n - 1].isEmpty
      ? null
      : Camino.words(stops[n - 1], Camino.maxName);

  /// Its name in the Controller's language, if it says something else.
  String? toldOf(int n) {
    final name = nameOf(n);
    if (name == null || n > told.length) return null;
    final other = told[n - 1].trim();
    return other.isEmpty || other.toLowerCase() == name.toLowerCase()
        ? null
        : other;
  }

  static GuideWay? of(Object? raw) {
    if (raw is! Map || raw['id'] is! String || raw['stops'] is! List) {
      return null;
    }
    List<String> words(Object? list) => [
      if (list is List)
        for (final s in list.take(Camino.maxStops)) s is String ? s : '',
    ];
    final stops = words(raw['stops']);
    return stops.length < 2
        ? null
        : GuideWay(
            id: raw['id'] as String,
            name: raw['name'] as String?,
            stops: stops,
            told: words(raw['tr']),
          );
  }
}

/// What a find is: each kind is counted on its own.
enum HallazgoKind { coleccionable, jefe, finale }

/// Something to find in a game: a kind of collectible (with how many there
/// are), a boss or an ending.
class Hallazgo {
  const Hallazgo({
    required this.id,
    required this.kind,
    required this.name,
    this.told,
    this.count = 1,
  });

  /// The same one, whatever the language: what's kept as found.
  final String id;
  final HallazgoKind kind;
  final String name;

  /// Its name in the Controller's language, if it says something else.
  final String? told;
  final int count;

  /// A boss's or an ending's name tells what comes: under a veil until it's
  /// found.
  bool get secret => kind != HallazgoKind.coleccionable;

  static Hallazgo? of(Object? raw, HallazgoKind kind) {
    if (raw is! Map) return null;
    final id = raw['id'], name = raw['n'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
      return null;
    }
    final told = raw['tr'];
    return Hallazgo(
      id: '${kind.name[0]}:$id',
      kind: kind,
      name: name,
      told: told is String && told.toLowerCase() != name.toLowerCase()
          ? told
          : null,
      count: switch (raw['c']) {
        final num c when c >= 1 => c.toInt(),
        _ => 1,
      },
    );
  }
}

/// How many of each find are theirs, by its id; none are left out.
abstract final class Hallados {
  static Map<String, int> of(Object? raw) => raw is! Map
      ? const {}
      : {
          for (final e in raw.entries.take(600))
            if (e.key is String && e.value is num && (e.value as num) >= 1)
              e.key as String: (e.value as num).toInt(),
        };

  static bool same(Map<String, int> a, Map<String, int> b) =>
      identical(a, b) ||
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}

/// Whose list of achievements a Controller is shown, by where they play.
enum LogrosFrom { playstation, steam }

/// What's known of a game to walk it whole: its ways and its achievements.
class GameGuide {
  const GameGuide({
    this.ways = const [],
    this.logros = const [],
    this.steam = const [],
    this.hours,
    this.runs,
    this.finds = const [],
    this.saves = false,
    this.again = false,
  });

  final List<GuideWay> ways;

  /// PlayStation's trophies, and Steam's achievements: they're seldom the
  /// same list.
  final List<Logro> logros, steam;

  /// About how long all the achievements take, and how many times through.
  final (double, double)? hours;
  final int? runs;

  /// Its collectibles, its bosses and its endings, in that order.
  final List<Hallazgo> finds;

  /// It can be saved by hand, and it has a New Game+.
  final bool saves, again;

  GuideWay? way(String? id) => ways.where((w) => w.id == id).firstOrNull;

  static GameGuide? of(Object? raw) {
    if (raw is! Map) return null;
    List<Object?> list(Object? v) => v is List ? v : const [];
    List<Logro> feats(Object? of) {
      final seen = <String>{};
      return [
        for (final f in list(of))
          if (Logro.of(f) case final l? when seen.add(l.id)) l,
      ];
    }

    final full = raw['full'];
    final hours = full is Map ? list(full['hours']) : const <Object?>[];
    final guide = GameGuide(
      ways: [for (final w in list(raw['ways'])) ?GuideWay.of(w)],
      logros: feats(raw['feats']),
      steam: feats(raw['steam']),
      hours: switch (hours) {
        [final num a, final num b] => (a.toDouble(), b.toDouble()),
        _ => null,
      },
      runs: full is Map ? (full['runs'] as num?)?.toInt() : null,
      finds: [
        for (final (key, kind) in const [
          ('items', HallazgoKind.coleccionable),
          ('bosses', HallazgoKind.jefe),
          ('ends', HallazgoKind.finale),
        ])
          for (final f in list(raw[key])) ?Hallazgo.of(f, kind),
      ],
      saves: raw['saves'] == 1,
      again: raw['again'] == 1,
    );
    return guide.ways.isEmpty &&
            guide.logros.isEmpty &&
            guide.steam.isEmpty &&
            guide.finds.isEmpty
        ? null
        : guide;
  }
}

/// A game's achievements where it's played: PlayStation has trophies of
/// four metals, the last one for having all the others; Steam its own list;
/// Xbox neither metals nor that last one. A Switch has none at all.
class LogrosList {
  const LogrosList(
    this.all, {
    required this.from,
    this.trophies = false,
    this.borrowed = false,
  });

  final List<Logro> all;
  final LogrosFrom from;

  /// They're called trophies there.
  final bool trophies;

  /// It's another platform's: there one or two may differ.
  final bool borrowed;

  /// Whether games have achievements at all on [platform].
  static bool any(String? platform) =>
      PlatformFamily.of(platform ?? '') != PlatformFamily.nintendo;

  static LogrosList of(GameGuide guide, String? platform) {
    if (!any(platform)) {
      return const LogrosList([], from: LogrosFrom.playstation);
    }
    final family = PlatformFamily.of(platform ?? '');
    final onSteam =
        family == PlatformFamily.pc || family == PlatformFamily.steamDeck;
    final from = guide.steam.isNotEmpty && (onSteam || guide.logros.isEmpty)
        ? LogrosFrom.steam
        : LogrosFrom.playstation;
    // An old console may be a PlayStation, and one not told, any.
    final trophies =
        from == LogrosFrom.playstation &&
        (family == null ||
            family == PlatformFamily.playstation ||
            family == PlatformFamily.retro);
    final all = from == LogrosFrom.steam ? guide.steam : guide.logros;
    return LogrosList(
      trophies
          ? all
          : [
              for (final l in all)
                if (l.tier != LogroTier.platino) l.plain,
            ],
      from: from,
      trophies: trophies && family == PlatformFamily.playstation,
      borrowed: switch (family) {
        null || PlatformFamily.retro => false,
        PlatformFamily.playstation => from != LogrosFrom.playstation,
        PlatformFamily.pc ||
        PlatformFamily.steamDeck => from != LogrosFrom.steam,
        _ => true,
      },
    );
  }
}

/// The achievements got in a game, each with its day, by their id.
abstract final class LogrosGot {
  /// More than any game has.
  static const most = 600;

  static Map<String, DateTime> of(Object? raw) => raw is! Map
      ? const {}
      : {
          for (final e in raw.entries.take(most))
            if (e.key is String && e.value is num)
              e.key as String: DateTime.fromMillisecondsSinceEpoch(
                (e.value as num).toInt(),
              ),
        };

  static Map<String, Object?> toMap(Map<String, DateTime> got) => {
    for (final e in got.entries) e.key: e.value.millisecondsSinceEpoch,
  };

  static bool same(Map<String, DateTime> a, Map<String, DateTime> b) =>
      identical(a, b) ||
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}
