import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ambiente/ambiente.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/sunny/movie_result.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

/// A title opened from Buscar: enough to show it again and go back to it.
class SeenTitle {
  const SeenTitle({
    required this.id,
    required this.title,
    this.image,
    this.year,
    this.series = false,
  });

  /// A movie's library id ("tmdb:129", "tv:1396") or a game's IGDB id.
  final String id;
  final String title;
  final String? image;
  final int? year;
  final bool series;

  factory SeenTitle.movie(MovieResult r) => SeenTitle(
    id: Movie.idFor(r.id, series: r.isSeries),
    title: r.title,
    image: MovieResult.image(r.poster, 'w185'),
    year: r.year,
    series: r.isSeries,
  );

  factory SeenTitle.game(GameResult r) => SeenTitle(
    id: '${r.id}',
    title: r.name,
    image: r.coverUrl(),
    year: r.year,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    't': title,
    'i': image,
    'y': year,
    's': series,
  };

  static SeenTitle? fromJson(Object? j) {
    if (j is! Map || j['id'] is! String || j['t'] is! String) return null;
    return SeenTitle(
      id: j['id'] as String,
      title: j['t'] as String,
      image: j['i'] as String?,
      year: (j['y'] as num?)?.toInt(),
      series: j['s'] == true,
    );
  }
}

String _key(Ambiente a) => 'search_seen_${a.name}';

/// At most this many titles are kept, newest first.
const _keep = 30;

/// What was opened from Buscar in [a], newest first (kept on the phone).
final searchSeenProvider = StreamProvider.family<List<SeenTitle>, Ambiente>(
  (ref, a) => ref.watch(prefsRepositoryProvider).watch(_key(a)).map((raw) {
    if (raw == null || raw.isEmpty) return const <SeenTitle>[];
    try {
      return [for (final j in jsonDecode(raw) as List) ?SeenTitle.fromJson(j)];
    } catch (_) {
      return const <SeenTitle>[];
    }
  }),
);

/// Puts [t] at the head of [a]'s history (once).
Future<void> rememberSeen(WidgetRef ref, Ambiente a, SeenTitle t) async {
  final prefs = ref.read(prefsRepositoryProvider);
  final raw = await prefs.watch(_key(a)).first;
  final now = <SeenTitle>[];
  if (raw != null && raw.isNotEmpty) {
    try {
      for (final j in jsonDecode(raw) as List) {
        if (SeenTitle.fromJson(j) case final s?) now.add(s);
      }
    } catch (_) {}
  }
  final list = [
    t,
    for (final s in now)
      if (s.id != t.id) s,
  ].take(_keep);
  await prefs.set(_key(a), jsonEncode([for (final s in list) s.toJson()]));
}

Future<void> forgetSeen(WidgetRef ref, Ambiente a) =>
    ref.read(prefsRepositoryProvider).set(_key(a), '');
