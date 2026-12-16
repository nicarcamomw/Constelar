import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/sunny/movie_filters.dart';
import '../../domain/sunny/movie_result.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

const _key = 'my_streamers';

final _rawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_key),
);

/// The streaming services the Controller has (chosen in Perfil, or from a
/// title's "where to watch"): kept with their names and logos, so they
/// show at once, before the country's list comes.
final myStreamersProvider = Provider<List<Streamer>>((ref) {
  final raw = ref.watch(_rawProvider).value;
  if (raw == null || raw.isEmpty) return const [];
  try {
    return [
      for (final s in jsonDecode(raw) as List)
        Streamer.fromJson(s as Map<String, dynamic>),
    ];
  } on Object {
    return const [];
  }
});

/// Adds [s] to the services kept, or takes it away.
Future<void> toggleMyStreamer(WidgetRef ref, Streamer s) {
  final now = [...ref.read(myStreamersProvider)];
  if (!now.remove(s)) now.add(s);
  return ref
      .read(prefsRepositoryProvider)
      .set(
        _key,
        jsonEncode([
          for (final x in now) {'id': x.id, 'name': x.name, 'logo': x.logo},
        ]),
      );
}

/// Of where a title streams, which are the Controller's own.
extension MyServices on List<Streamer> {
  bool has(WatchProvider p) => any((s) => sameService(p.name, s.name));

  /// [list] with the Controller's own first, the order kept otherwise.
  List<WatchProvider> mineFirst(List<WatchProvider> list) => [
    ...list.where(has),
    ...list.where((p) => !has(p)),
  ];
}
