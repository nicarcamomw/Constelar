import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/boveda_repositories.dart';
import '../../domain/entities/boveda.dart';
import '../../domain/entities/game.dart';
import '../../domain/repositories/boveda_repository.dart';
import 'cloud_providers.dart';
import 'library_providers.dart';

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

final bovedaProvider = Provider.family<Boveda?, String>((ref, id) {
  for (final b in ref.watch(bovedasProvider).value ?? const <Boveda>[]) {
    if (b.id == id) return b;
  }
  return null;
});

/// A Bóveda's worlds that are still in the library, newest arrival first.
final bovedaGamesProvider = Provider.family<List<Game>, String>((ref, id) {
  final boveda = ref.watch(bovedaProvider(id));
  if (boveda == null) return const [];
  final byId = {
    for (final g in ref.watch(gamesProvider).value ?? const <Game>[]) g.id: g,
  };
  return [
    for (final gid in boveda.gameIds.reversed)
      if (byId[gid] != null) byId[gid]!,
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

  Future<Boveda> create(String name, {String? withGame}) async {
    final now = _now();
    final b = Boveda(
      id: LibraryActions.newId(now),
      name: _clip(name),
      gameIds: [?withGame],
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
