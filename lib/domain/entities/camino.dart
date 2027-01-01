import 'game.dart' show LeadingCharacters;

/// A place on the way through a world: a chapter, a mission, a boss.
class Parada {
  const Parada({this.name, this.at, this.hours, this.note});

  /// As the Controller called it; null: only its number is known.
  final String? name;

  /// When it was reached; null for one passed before the way was written
  /// down, or jumped over.
  final DateTime? at;

  /// The world's hours then.
  final double? hours;

  /// What was about to be done there.
  final String? note;

  static Parada? of(Object? raw) => raw is! Map
      ? null
      : Parada(
          name: Camino.words(raw['name'], Camino.maxName),
          at: switch (raw['at']) {
            final num at => DateTime.fromMillisecondsSinceEpoch(at.toInt()),
            _ => null,
          },
          hours: switch (raw['hours']) {
            final num h => h.toDouble(),
            _ => null,
          },
          note: Camino.words(raw['note'], Camino.maxNote),
        );

  Map<String, Object?> toMap() => {
    'name': ?name,
    'at': ?at?.millisecondsSinceEpoch,
    'hours': ?hours,
    'note': ?note,
  };

  @override
  bool operator ==(Object other) =>
      other is Parada &&
      other.name == name &&
      other.at == at &&
      other.hours == hours &&
      other.note == note;

  @override
  int get hashCode => Object.hash(name, at, hours, note);
}

/// How far a world has been walked: the stops reached, in order, the last
/// one being where the Controller is. Each is a star of its constellation.
class Camino {
  const Camino._(this.stops, this.total, [this.way]);

  /// At the stop number [at] (from 1); the ones before it, passed already.
  factory Camino.start({
    required DateTime now,
    required double hours,
    int at = 1,
    int? total,
    String? name,
    String? note,
    String? way,
    String? Function(int n)? named,
  }) => Camino._(const [], null, way)
      .arrive(
        now: now,
        hours: hours,
        at: at,
        name: name,
        note: note,
        named: named,
      )
      .withTotal(total);

  /// The most stops it holds, and the most letters of a name and a note.
  static const maxStops = 200, maxName = 60, maxNote = 280;

  /// Never empty.
  final List<Parada> stops;

  /// How many there are, if it's known: never fewer than those reached.
  final int? total;

  /// The game's own way it follows (GuideWay.id); null: the Controller's.
  final String? way;

  Parada get here => stops.last;

  /// The number of the one they're at, from 1.
  int get at => stops.length;

  /// No more stops ahead, as far as it's known.
  bool get atEnd => total == at || at >= maxStops;

  /// How much of the world is behind: the stops left behind, of all there
  /// are. Null if nobody said how many.
  int? get percent =>
      total == null ? null : ((at - 1) / total! * 100).round().clamp(0, 100);

  static String? words(Object? raw, int most) {
    final t = raw is String ? raw.trim() : '';
    return t.isEmpty ? null : t.leading(most);
  }

  /// What [toMap] wrote; null for anything else.
  static Camino? of(Object? raw) {
    if (raw is! Map || raw['stops'] is! List) return null;
    final stops = [
      for (final s in (raw['stops'] as List).take(maxStops)) ?Parada.of(s),
    ];
    if (stops.isEmpty) return null;
    final total = raw['total'];
    return Camino._(
      stops,
      null,
      words(raw['way'], maxName),
    ).withTotal(total is num ? total.toInt() : null);
  }

  Map<String, Object?> toMap() => {
    'stops': [for (final s in stops) s.toMap()],
    'total': ?total,
    'way': ?way,
  };

  /// On to the next stop, or to the number [at] further on: those between
  /// are passed, with nothing known of them but what [named] calls them.
  Camino arrive({
    required DateTime now,
    required double hours,
    int? at,
    String? name,
    String? note,
    String? Function(int n)? named,
  }) {
    final to = (at ?? this.at + 1).clamp(1, maxStops);
    if (to <= this.at) return this;
    return Camino._(
      [
        ...stops,
        for (var i = this.at + 1; i < to; i++)
          Parada(name: words(named?.call(i), maxName)),
        Parada(
          name: words(name, maxName) ?? words(named?.call(to), maxName),
          // The cloud's precision, so it reads back the same.
          at: DateTime.fromMillisecondsSinceEpoch(now.millisecondsSinceEpoch),
          hours: hours,
          note: words(note, maxNote),
        ),
      ],
      null,
      way,
    ).withTotal(total);
  }

  /// These same stops on the game's own way [way], of [total]: those without
  /// a name take its own.
  Camino follow(
    String way, {
    required int total,
    required String? Function(int n) named,
  }) => Camino._(
    [
      for (final (i, s) in stops.indexed)
        s.name != null
            ? s
            : Parada(
                name: words(named(i + 1), maxName),
                at: s.at,
                hours: s.hours,
                note: s.note,
              ),
    ],
    null,
    way,
  ).withTotal(total);

  /// The stop at [index] with other words.
  Camino rewrite(int index, {required String? name, required String? note}) {
    if (index < 0 || index >= at) return this;
    final was = stops[index];
    return Camino._(
      [
        ...stops.take(index),
        Parada(
          name: words(name, maxName),
          at: was.at,
          hours: was.hours,
          note: words(note, maxNote),
        ),
        ...stops.skip(index + 1),
      ],
      total,
      way,
    );
  }

  /// Without the stop at [index]; null if it was the only one.
  Camino? without(int index) => index < 0 || index >= at
      ? this
      : at == 1
      ? null
      : Camino._([...stops.take(index), ...stops.skip(index + 1)], total, way);

  Camino withTotal(int? total) =>
      Camino._(stops, total?.clamp(at, maxStops).toInt(), way);

  /// The hours lived at the stop at [index], the world having [now]; null
  /// if it isn't known, or there's none to tell.
  double? spentAt(int index, double now) {
    final from = stops[index].hours;
    final to = index + 1 < at ? stops[index + 1].hours : now;
    if (from == null || to == null) return null;
    final spent = to - from;
    return spent * 60 < 1 ? null : spent;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Camino &&
          other.total == total &&
          other.way == way &&
          other.at == at &&
          stops.indexed.every((s) => other.stops[s.$1] == s.$2);

  @override
  int get hashCode => Object.hash(total, way, Object.hashAll(stops));
}
