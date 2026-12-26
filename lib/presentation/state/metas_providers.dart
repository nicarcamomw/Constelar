import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cloud/cloud_sync.dart' show CloudSync;
import '../../domain/entities/game.dart';
import '../../domain/logic/seron.dart';
import '../../domain/stats/metas.dart';
import '../../domain/sunny/movie.dart';
import 'cloud_providers.dart' show syncControllerProvider;
import 'library_providers.dart';
import 'movie_providers.dart' show moviesProvider;
import 'seron_providers.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

const _askedKey = 'metas_invitacion';

final _rawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(CloudSync.metasKey),
);

/// The year goals, of every year. None until read.
final metasProvider = Provider<Metas>(
  (ref) => Metas.parse(ref.watch(_rawProvider).value),
);

/// How much of a kind a year has; null until what it counts has come. Each
/// on its own, so a card is only drawn again when its number moves.
final metaValueProvider = Provider.family<int?, ({int year, MetaKind kind})>((
  ref,
  of,
) {
  final year = of.year;
  List<Game>? games() => ref.watch(gamesProvider).value;
  List<Movie>? movies() => ref.watch(moviesProvider).value;
  List<SeronEntry>? ledger() => ref.watch(seronLedgerProvider).value;
  switch (of.kind) {
    case MetaKind.mundos:
      final g = games();
      return g == null ? null : MetaCount.mundos(year, g);
    case MetaKind.horas:
      final g = games(), l = ledger();
      return g == null || l == null
          ? null
          : MetaCount.horas(year, g, l, arrivals: ref.watch(arrivalsProvider));
    case MetaKind.peliculas:
      final m = movies();
      return m == null ? null : MetaCount.peliculas(year, m);
    case MetaKind.series:
      final m = movies();
      return m == null ? null : MetaCount.series(year, m);
    case MetaKind.horasSunny:
      final m = movies(), l = ledger();
      return m == null || l == null ? null : MetaCount.horasSunny(year, m, l);
  }
});

final _askedRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_askedKey),
);

/// The year whose invitation was swiped away; -1 until read, so it doesn't
/// flash by on opening.
final metasAskedProvider = Provider<int?>((ref) {
  final raw = ref.watch(_askedRawProvider);
  return raw.hasValue ? int.tryParse(raw.value ?? '') : -1;
});

Future<void> dismissMetasAsk(WidgetRef ref, int year) =>
    ref.read(prefsRepositoryProvider).set(_askedKey, '$year');

/// This year's first goal reached and not yet told.
final metaDueProvider = Provider<Meta?>((ref) {
  // A library landing from the cloud: its goals may have been told already.
  if (ref.watch(syncControllerProvider.select((s) => s.arriving))) return null;
  final year = ref.watch(todayProvider).year;
  for (final m in ref.watch(metasProvider).all) {
    if (m.year != year || m.told) continue;
    final value = ref.watch(metaValueProvider((year: year, kind: m.kind)));
    if (value != null && value >= m.target) return m;
  }
  return null;
});

class MetasActions {
  MetasActions(this._ref);
  final Ref _ref;

  /// One change at a time, each on the goals as they're saved by then.
  Future<void> _queue = Future.value();

  Future<void> _edit(Metas Function(Metas now) change) {
    final next = _queue.then((_) async {
      final prefs = _ref.read(prefsRepositoryProvider);
      final now = Metas.parse(await prefs.watch(CloudSync.metasKey).first);
      await prefs.set(CloudSync.metasKey, change(now).encode());
    });
    _queue = next.catchError((Object _) {});
    return next;
  }

  /// Sets [year]'s goal of [kind]. One already reached as it's set has
  /// nothing to tell later.
  Future<void> set(int year, MetaKind kind, int target) {
    final value = _ref.read(metaValueProvider((year: year, kind: kind))) ?? 0;
    final n = target.clamp(1, Meta.most);
    return _edit((m) => m.withMeta(Meta(year, kind, n, told: value >= n)));
  }

  Future<void> remove(int year, MetaKind kind) =>
      _edit((m) => m.without(year, kind));

  /// Its "Meta cumplida" was said.
  Future<void> told(Meta meta) => _edit(
    (m) => m.find(meta.year, meta.kind) == meta
        ? m.withMeta(Meta(meta.year, meta.kind, meta.target, told: true))
        : m,
  );
}

final metasActionsProvider = Provider<MetasActions>(MetasActions.new);
