import 'dart:math' as math;

import 'camino.dart';

/// How a world with no end is told: by the rank the Controller plays at, or
/// season by season, by the place they're in.
enum RangoKind { rango, temporada }

/// The ranks of a game, from the lowest to the highest. A name that opens
/// with '#' is one the app says in its own language (`#gold`); any other, as
/// the Controller wrote it.
class Escala {
  const Escala(this.names, {this.levels = 0, this.down = false, this.tops = 0});

  /// For a game whose ranks aren't known.
  static const common = Escala([
    '#bronze',
    '#silver',
    '#gold',
    '#platinum',
    '#diamond',
    '#master',
  ], levels: 3);

  static const _valorant = Escala(
    [
      '#iron',
      '#bronze',
      '#silver',
      '#gold',
      '#platinum',
      '#diamond',
      '#ascendant',
      '#immortal',
      '#radiant',
    ],
    levels: 3,
    tops: 1,
  );
  static const _streetFighter = Escala(
    [
      '#rookie',
      '#iron',
      '#bronze',
      '#silver',
      '#gold',
      '#platinum',
      '#diamond',
      '#master',
    ],
    levels: 5,
    tops: 1,
  );
  static const _overwatch = Escala(
    [
      '#bronze',
      '#silver',
      '#gold',
      '#platinum',
      '#diamond',
      '#master',
      '#grandmaster',
      '#champion',
    ],
    levels: 5,
    down: true,
  );

  static const _league = Escala(
    [
      '#iron',
      '#bronze',
      '#silver',
      '#gold',
      '#platinum',
      '#emerald',
      '#diamond',
      '#master',
      '#grandmaster',
      '#challenger',
    ],
    levels: 4,
    down: true,
    tops: 3,
  );

  /// Those known, by the game's id in IGDB.
  static const known = <int, Escala>{
    191692: _streetFighter,
    343673: _streetFighter,
    126459: _valorant,
    8173: _overwatch,
    125174: _overwatch,
    // Rocket League.
    11198: Escala(
      [
        '#bronze',
        '#silver',
        '#gold',
        '#platinum',
        '#diamond',
        '#champion',
        '#grandChampion',
        '#supersonic',
      ],
      levels: 3,
      tops: 1,
    ),
    // League of Legends, and Teamfight Tactics.
    115: _league,
    120176: _league,
    // Apex Legends.
    114795: Escala(
      [
        '#rookie',
        '#bronze',
        '#silver',
        '#gold',
        '#platinum',
        '#diamond',
        '#master',
        '#predator',
      ],
      levels: 4,
      down: true,
      tops: 2,
    ),
    // Rainbow Six Siege.
    7360: Escala(
      [
        '#copper',
        '#bronze',
        '#silver',
        '#gold',
        '#platinum',
        '#emerald',
        '#diamond',
        '#champion',
      ],
      levels: 5,
      down: true,
      tops: 1,
    ),
  };

  /// The most ranks it holds, letters of one, and levels in each.
  static const maxNames = 40, maxName = 30, maxLevels = 10;

  final List<String> names;

  /// How many levels each rank has; 0: none.
  final int levels;

  /// Level 1 is the highest of a rank, not the lowest.
  final bool down;

  /// How many of the highest ranks have no levels.
  final int tops;

  /// How many levels the rank [tier] has.
  int levelsOf(int tier) => tier >= names.length - tops ? 0 : levels;

  /// How high [tier] and [level] are: a whole number for each rank, and its
  /// levels between one and the next.
  double height(int tier, int? level) {
    final of = levelsOf(tier);
    if (level == null || of == 0) return tier.toDouble();
    final n = level.clamp(1, of);
    return tier + (down ? of - n : n - 1) / of;
  }

  /// The names written [raw], one after another, separated by commas or
  /// lines: with no blanks nor repeated.
  static List<String> read(String raw) {
    final seen = <String>{};
    return [
      for (final part in raw.split(RegExp('[,;\n、，]')))
        if (Camino.words(part, maxName) case final n?
            when seen.length < maxNames && seen.add(n.toLowerCase()))
          // '#' is the app's.
          n.startsWith('#') ? n.substring(1).trim() : n,
    ].where((n) => n.isNotEmpty).toList();
  }

  static Escala? of(Object? raw) {
    if (raw is! Map || raw['names'] is! List) return null;
    final names = [
      for (final n in (raw['names'] as List).take(maxNames))
        ?Camino.words(n, maxName),
    ];
    if (names.isEmpty) return null;
    int number(Object? v, int most) =>
        v is num ? v.toInt().clamp(0, most).toInt() : 0;
    return Escala(
      names,
      levels: number(raw['levels'], maxLevels),
      down: raw['down'] == true,
      tops: number(raw['tops'], names.length),
    );
  }

  Map<String, Object?> toMap() => {
    'names': names,
    if (levels > 0) 'levels': levels,
    if (down) 'down': true,
    if (tops > 0) 'tops': tops,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Escala &&
          other.levels == levels &&
          other.down == down &&
          other.tops == tops &&
          other.names.length == names.length &&
          names.indexed.every((n) => other.names[n.$1] == n.$2);

  @override
  int get hashCode => Object.hash(Object.hashAll(names), levels, down, tops);
}

/// How the Controller was doing one day: a star of the constellation.
class Marca {
  const Marca({
    required this.at,
    this.season = 1,
    this.tier = 0,
    this.level,
    this.place = 1,
    this.won,
    this.drawn,
    this.lost,
    this.note,
  });

  final DateTime at;
  final int season;

  /// Their rank, as its place in [Escala.names], and the level in it.
  final int tier;
  final int? level;

  /// Their place in the table, and the matches, if they were told.
  final int place;
  final int? won, drawn, lost;
  final String? note;

  /// The highest season, place and count it holds.
  static const maxSeason = 999, maxPlace = 999, maxCount = 9999;

  static Marca? of(Object? raw) {
    if (raw is! Map || raw['at'] is! num) return null;
    int? number(String key, int least, int most) => switch (raw[key]) {
      final num n => n.toInt().clamp(least, most).toInt(),
      _ => null,
    };
    return Marca(
      at: DateTime.fromMillisecondsSinceEpoch((raw['at'] as num).toInt()),
      season: number('season', 1, maxSeason) ?? 1,
      tier: number('tier', 0, Escala.maxNames - 1) ?? 0,
      level: number('level', 1, Escala.maxLevels),
      place: number('place', 1, maxPlace) ?? 1,
      won: number('won', 0, maxCount),
      drawn: number('drawn', 0, maxCount),
      lost: number('lost', 0, maxCount),
      note: Camino.words(raw['note'], Camino.maxNote),
    );
  }

  Map<String, Object?> toMap() => {
    'at': at.millisecondsSinceEpoch,
    if (season != 1) 'season': season,
    if (tier != 0) 'tier': tier,
    'level': ?level,
    if (place != 1) 'place': place,
    'won': ?won,
    'drawn': ?drawn,
    'lost': ?lost,
    'note': ?note,
  };

  /// Tidied up: the cloud's precision, so it reads back the same, and only
  /// what can be.
  Marca get _kept => Marca.of(toMap())!;

  Marca _with({DateTime? at, int? tier, int? Function()? level}) => Marca(
    at: at ?? this.at,
    season: season,
    tier: tier ?? this.tier,
    level: level == null ? this.level : level(),
    place: place,
    won: won,
    drawn: drawn,
    lost: lost,
    note: note,
  );

  Marca withNote(String? note) => Marca(
    at: at,
    season: season,
    tier: tier,
    level: level,
    place: place,
    won: won,
    drawn: drawn,
    lost: lost,
    note: Camino.words(note, Camino.maxNote),
  );

  /// Tells the same of how it was going, whenever it was and whatever its
  /// note.
  bool sameAs(Marca o) =>
      o.season == season &&
      o.tier == tier &&
      o.level == level &&
      o.place == place &&
      o.won == won &&
      o.drawn == drawn &&
      o.lost == lost;

  @override
  bool operator ==(Object other) =>
      other is Marca && sameAs(other) && other.at == at && other.note == note;

  @override
  int get hashCode =>
      Object.hash(at, season, tier, level, place, won, drawn, lost, note);
}

/// How a Controller has been doing in a world with no end, in order: each
/// change of rank, or each season, is a star, higher the better it went.
class Rango {
  const Rango._(this.kind, this.scale, this.teams, this.marks);

  factory Rango.start(
    RangoKind kind,
    Marca first, {
    Escala scale = Escala.common,
    int teams = 20,
  }) => Rango._(kind, scale, teams.clamp(2, Marca.maxPlace), [
    first._kept,
  ])._fitted();

  /// The most it holds: past it, the oldest go.
  static const maxMarks = 400;

  final RangoKind kind;
  final Escala scale;

  /// How many are in the table.
  final int teams;

  /// Never empty; the last is how it's going now.
  final List<Marca> marks;

  Marca get here => marks.last;

  /// How high [m] is. The first place is the highest.
  double height(Marca m) => kind == RangoKind.rango
      ? scale.height(m.tier, m.level)
      : 1 - (m.place - 1) / (teams - 1);

  /// The best of all, the first time it was reached.
  int get best {
    var at = 0;
    for (var i = 1; i < marks.length; i++) {
      if (height(marks[i]) > height(marks[at])) at = i;
    }
    return at;
  }

  /// How many seasons have been told.
  int get seasons => {for (final m in marks) m.season}.length;

  /// How it's going now. A season has one mark, so telling it again changes
  /// it; and a rank told again is the same one, with its new note.
  Rango told(Marca m, {int? teams}) {
    final to = math.max(teams ?? this.teams, m.place).clamp(2, Marca.maxPlace);
    final again = kind == RangoKind.temporada
        ? m.season == here.season
        : m.sameAs(here);
    final next = [
      ...again ? marks.take(marks.length - 1) : marks,
      // The day a rank was reached stays.
      (again && kind == RangoKind.rango ? m._with(at: here.at) : m)._kept,
    ];
    return Rango._(
      kind,
      scale,
      to,
      next.length > maxMarks ? next.sublist(next.length - maxMarks) : next,
    )._fitted();
  }

  /// The mark at [index] as [m].
  Rango rewrite(int index, Marca m, {int? teams}) =>
      index < 0 || index >= marks.length
      ? this
      : Rango._(
          kind,
          scale,
          math.max(teams ?? this.teams, m.place).clamp(2, Marca.maxPlace),
          [...marks.take(index), m._kept, ...marks.skip(index + 1)],
        )._fitted();

  /// Without the mark at [index]; null if it was the only one.
  Rango? without(int index) => index < 0 || index >= marks.length
      ? this
      : marks.length == 1
      ? null
      : Rango._(kind, scale, teams, [
          ...marks.take(index),
          ...marks.skip(index + 1),
        ]);

  /// With other ranks: each mark goes to the one with its name, or, if it's
  /// no longer there (written another way), to the one in its place.
  Rango withScale(Escala next) => Rango._(kind, next, teams, [
    for (final m in marks)
      m._with(
        tier: switch (next.names.indexOf(
          scale.names[m.tier.clamp(0, scale.names.length - 1)],
        )) {
          -1 => m.tier,
          final i => i,
        },
      ),
  ])._fitted();

  /// No mark out of its ranks, nor of its table.
  Rango _fitted() {
    Marca fit(Marca m) {
      final tier = m.tier.clamp(0, scale.names.length - 1).toInt();
      final of = scale.levelsOf(tier);
      final level = of == 0 ? null : m.level?.clamp(1, of).toInt();
      return tier == m.tier && level == m.level
          ? m
          : m._with(tier: tier, level: () => level);
    }

    return Rango._(
      kind,
      scale,
      marks.fold(teams, (most, m) => math.max(most, m.place)),
      kind == RangoKind.rango ? [for (final m in marks) fit(m)] : marks,
    );
  }

  /// What [toMap] wrote; null for anything else.
  static Rango? of(Object? raw) {
    if (raw is! Map || raw['marks'] is! List) return null;
    final kind = RangoKind.values.where((k) => k.name == raw['kind']);
    final marks = [for (final m in raw['marks'] as List) ?Marca.of(m)];
    if (kind.isEmpty || marks.isEmpty) return null;
    final teams = raw['teams'];
    return Rango._(
      kind.first,
      Escala.of(raw['scale']) ?? Escala.common,
      teams is num ? teams.toInt().clamp(2, Marca.maxPlace).toInt() : 20,
      marks.length > maxMarks ? marks.sublist(marks.length - maxMarks) : marks,
    )._fitted();
  }

  Map<String, Object?> toMap() => {
    'kind': kind.name,
    if (kind == RangoKind.rango) 'scale': scale.toMap() else 'teams': teams,
    'marks': [for (final m in marks) m.toMap()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Rango &&
          other.kind == kind &&
          other.marks.length == marks.length &&
          (kind == RangoKind.rango
              ? other.scale == scale
              : other.teams == teams) &&
          marks.indexed.every((m) => other.marks[m.$1] == m.$2);

  @override
  int get hashCode => Object.hash(
    kind,
    kind == RangoKind.rango ? scale : teams,
    Object.hashAll(marks),
  );
}

/// Played by rank, though IGDB gives them a single player mode:
/// both Counter-Strikes (CS:GO and 2), PUBG, Fortnite and Hearthstone.
const _ranked = {1372, 242408, 27789, 1905, 1279};

/// How a game that isn't followed by chapters is told, by what's known of
/// it: its [genres], and the [modes] it's played in. Null: by chapters.
RangoKind? rangoKindOf({
  required int? igdbId,
  required List<String> genres,
  List<String> modes = const [],
}) {
  if (Escala.known.containsKey(igdbId) || _ranked.contains(igdbId)) {
    return RangoKind.rango;
  }
  final kinds = genres.toSet();
  // A story mode, as many fighting games have, isn't what they're played
  // for; a whole RPG with fights is.
  if (kinds.contains('Lucha') && !kinds.contains('RPG')) return RangoKind.rango;
  // These have a story of their own, whatever else they are.
  const told = {'RPG', 'Aventura', 'Narrativo', 'Terror', 'Metroidvania'};
  if (kinds.intersection(told).isEmpty &&
      !kinds.contains('Shooter') &&
      !kinds.contains('Plataformas') &&
      (kinds.contains('Deportes') || kinds.contains('Carreras'))) {
    return RangoKind.temporada;
  }
  // Only online: there's nobody's story to get to the end of.
  // A world to live in (an MMO) has no ranks, and has its chapters.
  return modes.isNotEmpty &&
          !modes.contains('single') &&
          !modes.contains('split') &&
          !modes.contains('mmo') &&
          modes.any(const {'multi', 'royale'}.contains)
      ? RangoKind.rango
      : null;
}
