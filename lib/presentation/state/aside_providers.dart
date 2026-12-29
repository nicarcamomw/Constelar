import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ambiente/ambiente.dart';
import '../../domain/logic/set_aside.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

String _key(Ambiente world) => switch (world) {
  Ambiente.tsuki => SetAside.tsukiKey,
  Ambiente.sunny => SetAside.sunnyKey,
};

final _rawProvider = StreamProvider.family<String?, Ambiente>(
  (ref, world) => ref.watch(prefsRepositoryProvider).watch(_key(world)),
);

/// What doesn't interest the Controller, in each world.
final asideProvider = Provider.family<SetAside, Ambiente>(
  (ref, world) => SetAside.parse(ref.watch(_rawProvider(world)).value),
);

/// Puts titles aside and brings them back.
class AsideActions {
  AsideActions(this._ref);
  final Ref _ref;

  /// One at a time, each on what the one before left written.
  Future<void> _last = Future.value();

  Future<void> _change(Ambiente world, SetAside Function(SetAside) to) {
    final prefs = _ref.read(prefsRepositoryProvider), key = _key(world);
    return _last = _last.catchError((Object _) {}).then((_) async {
      final now = SetAside.parse(await prefs.watch(key).first);
      await prefs.set(key, to(now).encode());
    });
  }

  Future<void> add(Ambiente world, AsideTitle t) =>
      _change(world, (now) => now.plus(t));

  Future<void> remove(Ambiente world, AsideTitle t) =>
      _change(world, (now) => now.minus(t));
}

final asideActionsProvider = Provider<AsideActions>(AsideActions.new);
