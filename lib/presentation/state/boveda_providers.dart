import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/boveda_repositories.dart';
import '../../domain/ambiente/ambiente.dart';
import '../../domain/entities/boveda.dart';
import '../../domain/entities/game.dart';
import '../../domain/repositories/boveda_repository.dart';
import '../../domain/sunny/movie.dart';
import 'cloud_providers.dart';
import 'library_providers.dart';
import 'movie_providers.dart';

final bovedaRepositoryProvider = Provider<BovedaRepository>((ref) {
  if (kIsWeb) {
    final repo = MemoryBovedaRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  return DriftBovedaRepository(ref.watch(databaseProvider));
});

final bovedasProvider = StreamProvider<List<Boveda>>(
  (ref) => ref.watch(bovedaRepositoryProvider).watchAll(),
);

/// The Bóvedas of one ambiente: Tsuki's of games, Sunny's of movies and
/// series.
final bovedasInProvider = Provider.family<List<Boveda>, Ambiente>(
  (ref, ambiente) => [
    for (final b in ref.watch(bovedasProvider).value ?? const <Boveda>[])
      if (b.ambiente == ambiente) b,
  ],
);

final bovedaProvider = Provider.family<Boveda?, String>((ref, id) {
  for (final b in ref.watch(bovedasProvider).value ?? const <Boveda>[]) {
    if (b.id == id) return b;
  }
  return null;
});

/// Something kept in a Bóveda, as its shelf shows it: a world of Tsuki
/// ([game]) or a title of Sunny ([poster]).
class BovedaItem {
  BovedaItem.game(Game this.game)
    : title = game.title,
      poster = null,
      route = '/juego/${game.id}';

  BovedaItem.movie(Movie m)
    : title = m.title,
      game = null,
      poster = m.posterUrl,
      route = '/pelicula/${Uri.encodeComponent(m.id)}';

  /// A title of Sunny's that isn't in the library (a public Bóveda's).
  BovedaItem.poster(this.title, this.poster) : game = null, route = '';

  final String title;
  final Game? game;
  final String? poster;

  /// Its ficha.
  final String route;
}

/// What a Bóveda keeps that's still in the library, newest arrival first.
final bovedaItemsProvider = Provider.family<List<BovedaItem>, String>((
  ref,
  id,
) {
  final boveda = ref.watch(bovedaProvider(id));
  if (boveda == null) return const [];
  if (boveda.isSunny) {
    final byId = {
      for (final m in ref.watch(moviesProvider).value ?? const <Movie>[])
        m.id: m,
    };
    return [
      for (final mid in boveda.gameIds.reversed)
        if (byId[mid] case final m?) BovedaItem.movie(m),
    ];
  }
  final byId = {
    for (final g in ref.watch(gamesProvider).value ?? const <Game>[]) g.id: g,
  };
  return [
    for (final gid in boveda.gameIds.reversed)
      if (byId[gid] case final g?) BovedaItem.game(g),
  ];
});

class BovedaActions {
  BovedaActions(this._repo, this._now);

  final BovedaRepository _repo;
  final DateTime Function() _now;

  /// Names stay short enough for anyone's screen (and the public copy).
  static String _clip(String name) {
    final t = name.trim();
    return t.length <= maxName ? t : t.leading(maxName).trimRight();
  }

  static const maxName = 60;

  /// [holding]: the first thing in it, a game of Tsuki's or a title of
  /// Sunny's as [ambiente] says.
  Future<Boveda> create(
    String name, {
    Ambiente ambiente = Ambiente.tsuki,
    String? holding,
  }) async {
    final now = _now();
    final b = Boveda(
      id:
          '${ambiente == Ambiente.sunny ? Boveda.sunnyPrefix : ''}'
          '${LibraryActions.newId(now)}',
      name: _clip(name),
      gameIds: [?holding],
      createdAt: now,
      updatedAt: now,
    );
    await _repo.save(b);
    return b;
  }

  /// Puts the world in, or takes it out if it's already there.
  Future<void> toggle(Boveda b, String gameId) => _repo.save(
    b.copyWith(
      gameIds: b.holds(gameId)
          ? [
              for (final id in b.gameIds)
                if (id != gameId) id,
            ]
          : [...b.gameIds, gameId],
      updatedAt: _now(),
    ),
  );

  Future<void> setPublic(Boveda b, bool isPublic) =>
      _repo.save(b.copyWith(isPublic: isPublic, updatedAt: _now()));

  Future<void> rename(Boveda b, String name) =>
      _repo.save(b.copyWith(name: _clip(name), updatedAt: _now()));

  Future<void> delete(Boveda b) => _repo.delete(b.id);

  /// Undoes [delete].
  Future<void> restore(Boveda b) => _repo.save(b.copyWith(updatedAt: _now()));
}

final bovedaActionsProvider = Provider<BovedaActions>(
  (ref) => BovedaActions(
    ref.watch(bovedaRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

/// Everyone's public Bóvedas, newest first. Refresh with ref.invalidate.
final publicBovedasProvider = FutureProvider.autoDispose<List<PublicBoveda>>((
  ref,
) async {
  final docs = await ref.watch(cloudStoreProvider).readPublic();
  return [for (final e in docs.entries) ?PublicBoveda.fromDoc(e.key, e.value)];
}, retry: (_, _) => null);
