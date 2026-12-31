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

/// Whether a Bóveda can be made public and everyone's can be walked. Closed
/// until what others write can be reported and its owner blocked, as Google
/// Play asks (docs/FICHA_PLAY.md): until then none is shown nor sent.
final publicBovedasOpenProvider = Provider<bool>(
  (_) => const bool.fromEnvironment('BOVEDAS_PUBLICAS'),
);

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
    : id = game.id,
      title = game.title,
      movie = null,
      poster = null,
      route = '/juego/${game.id}';

  BovedaItem.movie(Movie m)
    : id = m.id,
      title = m.title,
      game = null,
      movie = m,
      poster = m.posterUrl,
      route = '/pelicula/${Uri.encodeComponent(m.id)}';

  /// A title of Sunny's that isn't in the library (a public Bóveda's).
  BovedaItem.poster(this.title, this.poster)
    : id = '',
      game = null,
      movie = null,
      route = '';

  final String id;
  final String title;
  final Game? game;
  final Movie? movie;
  final String? poster;

  /// Its ficha.
  final String route;

  /// What its cover flies to its ficha by: the ficha's own, and that of the
  /// same title in Biblioteca. Null for one that isn't in the library.
  String? get heroTag => switch (this) {
    BovedaItem(game: _?) => 'cover-$id',
    BovedaItem(movie: _?) => 'poster:$id',
    _ => null,
  };
}

/// [items] of [boveda], the one chosen for its face first.
List<BovedaItem> bovedaFaces(Boveda boveda, List<BovedaItem> items) {
  final at = items.indexWhere((i) => i.id == boveda.coverId);
  if (at <= 0) return items;
  return [
    items[at],
    for (final (i, item) in items.indexed)
      if (i != at) item,
  ];
}

/// What a Bóveda keeps that's still in the library, in its order: the
/// newest arrival first, or as the Controller put them.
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

/// All the library has that a Bóveda of an ambiente may keep, the latest
/// touched first.
final bovedaLibraryProvider = Provider.autoDispose
    .family<List<BovedaItem>, Ambiente>((ref, ambiente) {
      switch (ambiente) {
        case Ambiente.tsuki:
          final games = [...?ref.watch(gamesProvider).value]
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return [for (final g in games) BovedaItem.game(g)];
        case Ambiente.sunny:
          final movies = [...?ref.watch(moviesProvider).value]
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return [for (final m in movies) BovedaItem.movie(m)];
      }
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
    String? note,
  }) async {
    final now = _now();
    final b = Boveda(
      id:
          '${ambiente == Ambiente.sunny ? Boveda.sunnyPrefix : ''}'
          '${LibraryActions.newId(now)}',
      name: _clip(name),
      gameIds: [?holding],
      note: Boveda.noteOf(note),
      createdAt: now,
      updatedAt: now,
    );
    await _repo.save(b);
    return b;
  }

  /// One change at a time, each on the Bóveda as it's kept by then: several
  /// titles ticked in a hurry all go in, none over another.
  Future<void> _queue = Future.value();

  Future<void> _inTurn(Future<void> Function() edit) {
    final next = _queue.then((_) => edit());
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  Future<void> _edit(Boveda b, Boveda Function(Boveda now) change) =>
      _inTurn(() async {
        final all = await _repo.watchAll().first;
        final kept = all.where((x) => x.id == b.id).firstOrNull;
        if (kept != null) await _repo.save(change(kept));
      });

  /// Puts the world in, or takes it out if it's already there.
  Future<void> toggle(Boveda b, String gameId) => _edit(
    b,
    (now) => now.copyWith(
      gameIds: now.holds(gameId)
          ? [
              for (final id in now.gameIds)
                if (id != gameId) id,
            ]
          : [...now.gameIds, gameId],
      updatedAt: _now(),
    ),
  );

  Future<void> setPublic(Boveda b, bool isPublic) =>
      _edit(b, (now) => now.copyWith(isPublic: isPublic, updatedAt: _now()));

  /// Its name and what it's about.
  Future<void> describe(Boveda b, String name, String? note) => _edit(
    b,
    (now) => now.copyWith(
      name: _clip(name),
      note: Boveda.noteOf(note),
      updatedAt: _now(),
    ),
  );

  /// The title it shows itself with, or null for the first in it.
  Future<void> setCover(Boveda b, String? id) =>
      _edit(b, (now) => now.copyWith(coverId: id, updatedAt: _now()));

  /// Its titles in the Controller's own order, first to last.
  Future<void> setOrder(Boveda b, List<String> shown) => _edit(
    b,
    (now) => now.copyWith(gameIds: now.ordered(shown), updatedAt: _now()),
  );

  /// After any change still on its way: one that landed later would bring
  /// the Bóveda back.
  Future<void> delete(Boveda b) => _inTurn(() => _repo.delete(b.id));

  /// Undoes [delete].
  Future<void> restore(Boveda b) =>
      _inTurn(() => _repo.save(b.copyWith(updatedAt: _now())));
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
