import 'dart:convert';

/// A title the Controller isn't interested in: enough of it to show it in a
/// list, and to know it when it comes again.
class AsideTitle {
  const AsideTitle({
    required this.id,
    required this.title,
    this.series = false,
    this.art,
  });

  /// IGDB's or TMDB's.
  final int id;

  /// TMDB counts films and series apart.
  final bool series;
  final String title;

  /// Its poster or cover, as each world names it.
  final String? art;

  (int, bool) get key => (id, series);

  static AsideTitle? _parse(Object? j) => switch (j) {
    {'id': final int id, 'title': final String title} => AsideTitle(
      id: id,
      title: title,
      series: j['series'] == true,
      art: j['art'] is String ? j['art'] as String : null,
    ),
    _ => null,
  };

  Map<String, Object?> _encode() => {
    'id': id,
    'title': title,
    if (series) 'series': true,
    'art': ?art,
  };

  @override
  bool operator ==(Object other) =>
      other is AsideTitle &&
      other.key == key &&
      other.title == title &&
      other.art == art;

  @override
  int get hashCode => Object.hash(key, title, art);
}

/// What the Controller said doesn't interest them, the last one first:
/// Explorar and "Sorpréndeme" don't bring it again.
class SetAside {
  SetAside([Iterable<AsideTitle> titles = const []])
    : titles = List.unmodifiable(
        {for (final t in titles) t.key: t}.values.take(most),
      );

  final List<AsideTitle> titles;
  late final _keys = {for (final t in titles) t.key};

  /// The oldest ones are let go past these: the list travels whole.
  static const most = 400;

  static const tsukiKey = 'aside_tsuki', sunnyKey = 'aside_sunny';

  bool has(int id, {bool series = false}) => _keys.contains((id, series));

  SetAside plus(AsideTitle t) => SetAside([t, ...titles]);

  SetAside minus(AsideTitle t) => SetAside([
    for (final x in titles)
      if (x.key != t.key) x,
  ]);

  /// This phone's and [theirs], both changed since [was]: what either put
  /// aside, less what either brought back.
  SetAside join(SetAside was, SetAside theirs) => SetAside([
    for (final t in [...titles, ...theirs.titles])
      if (!was._keys.contains(t.key) ||
          (_keys.contains(t.key) && theirs._keys.contains(t.key)))
        t,
  ]);

  static SetAside parse(String? raw) {
    if (raw == null || raw.isEmpty) return SetAside();
    try {
      return SetAside([
        for (final j in jsonDecode(raw) as List) ?AsideTitle._parse(j),
      ]);
    } on Object {
      return SetAside();
    }
  }

  String encode() => jsonEncode([for (final t in titles) t._encode()]);
}
