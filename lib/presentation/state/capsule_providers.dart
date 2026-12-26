import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/capsule.dart';
import 'library_providers.dart';
import 'movie_providers.dart' show moviesProvider;

/// A title's capsule, and whether it can be read by now.
typedef KeptCapsule = ({String title, Capsule capsule, bool open, bool sunny});

/// Every capsule there is, by its title's id; null while a library loads.
final capsulesProvider = Provider<Map<String, KeptCapsule>?>((ref) {
  final games = ref.watch(gamesProvider).value;
  final movies = ref.watch(moviesProvider).value;
  if (games == null || movies == null) return null;
  return {
    for (final g in games)
      if (g.capsule case final c?)
        g.id: (title: g.title, capsule: c, open: g.status.isStar, sunny: false),
    for (final m in movies)
      if (m.capsule case final c?)
        m.id: (title: m.title, capsule: c, open: m.status.isSeen, sunny: true),
  };
});

/// The ones [now] that were closed [before]: their titles were just
/// finished. One that comes already open (a library landing, a delete taken
/// back) isn't news.
List<KeptCapsule> justOpened(
  Map<String, KeptCapsule>? before,
  Map<String, KeptCapsule>? now,
) => [
  if (before != null && now != null)
    for (final MapEntry(:key, :value) in now.entries)
      if (value.open && before[key]?.open == false) value,
];
