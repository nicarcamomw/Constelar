import 'ambiente.dart';

/// The pieces of Inicio under the moon and the sun that the Controller can
/// put in order or leave out, as they come unless changed. What's under way
/// and the light gathered stay on top: they're what Inicio is for.
enum HomeCard {
  /// The world at a glance: numbers, the week and the latest.
  glance,

  /// Tu año, in its season. Beside its neighbour, the goals, when both show.
  year,
  metas,

  /// Tu semana, on Sundays.
  week,

  /// Un día como hoy: what this date brought in earlier years.
  memory,
  travesias,

  /// Tsuki: the world that has waited longest.
  sleeping(only: Ambiente.tsuki),

  /// Tsuki: worlds like the best loved one.
  liked(only: Ambiente.tsuki);

  const HomeCard({this.only});

  /// The one world that has it; null: both.
  final Ambiente? only;

  static List<HomeCard> of(Ambiente a) => [
    for (final c in values)
      if (c.only == null || c.only == a) c,
  ];
}

/// How one world's Inicio is arranged: every piece it has, in order, and
/// which are left out.
class HomeLayout {
  const HomeLayout._(this.ambiente, this.order, this.off);

  factory HomeLayout.usual(Ambiente a) =>
      HomeLayout._(a, HomeCard.of(a), const {});

  /// Reads what [encode] wrote. A piece it doesn't name (newer than the
  /// arrangement) goes after the one it usually follows; names not known
  /// here are skipped.
  factory HomeLayout.parse(Ambiente a, String? raw) {
    final usual = HomeCard.of(a);
    final order = <HomeCard>[];
    final off = <HomeCard>{};
    for (final word in (raw ?? '').split(',')) {
      final out = word.startsWith('-');
      final name = out ? word.substring(1) : word;
      final card = usual.where((c) => c.name == name).firstOrNull;
      if (card == null || order.contains(card)) continue;
      order.add(card);
      if (out) off.add(card);
    }
    for (final (i, card) in usual.indexed) {
      if (order.contains(card)) continue;
      order.insert(i == 0 ? 0 : order.indexOf(usual[i - 1]) + 1, card);
    }
    return HomeLayout._(a, order, off);
  }

  final Ambiente ambiente;
  final List<HomeCard> order;
  final Set<HomeCard> off;

  /// What shows, first to last.
  Iterable<HomeCard> get shown => order.where((c) => !off.contains(c));

  bool get isUsual => encode().isEmpty;

  /// The piece at [from] to the place [to] (counted without it).
  HomeLayout moved(int from, int to) {
    final next = [...order];
    next.insert(to, next.removeAt(from));
    return HomeLayout._(ambiente, next, off);
  }

  HomeLayout withCard(HomeCard card, {required bool on}) => HomeLayout._(
    ambiente,
    order,
    on ? ({...off}..remove(card)) : {...off, card},
  );

  /// "travesias,-week,…": the names in order, a dash before those left out.
  /// Empty as it usually comes.
  String encode() {
    final usual = HomeCard.of(ambiente);
    final same =
        off.isEmpty &&
        [for (final (i, c) in order.indexed) c == usual[i]].every((s) => s);
    if (same) return '';
    return [for (final c in order) '${off.contains(c) ? '-' : ''}${c.name}']
        .join(',');
  }
}
