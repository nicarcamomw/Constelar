import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/sunny/ciclo.dart';
import 'seron_providers.dart';
import 'sky_providers.dart' show prefsRepositoryProvider;

const _chosenKey = 'sunny_ciclo';
const _celebratedKey = 'sunny_ciclo_celebrado';

final _chosenProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_chosenKey),
);

final _celebratedProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_celebratedKey),
);

/// The Ciclo Sunny shows, once the saved choice is read: for the app's
/// opening, to have that Sun's pictures ready before the first frame.
final cicloSolarReadyProvider = FutureProvider<CicloSolar>((ref) async {
  await ref.watch(_chosenProvider.future);
  return ref.read(cicloSolarProvider);
});

/// Sunny's own level (Solen), which opens the Ciclos.
final _levelProvider = Provider<int>(
  (ref) => ref.watch(solenStandingProvider).level,
);

/// The Ciclo Sunny shows: the one the Controller chose, while it's open;
/// otherwise the deepest open one.
final cicloSolarProvider = Provider<CicloSolar>((ref) {
  final level = ref.watch(_levelProvider);
  final chosen = CicloSolar.byName(ref.watch(_chosenProvider).value);
  if (chosen != null && chosen.isOpenAt(level)) return chosen;
  return CicloSolar.latestAt(level);
});

/// A Ciclo that opened since the last one celebrated, to celebrate once.
/// Null while the saved state loads, and for Ciclo I (open from the start).
final cicloNuevoProvider = Provider<CicloSolar?>((ref) {
  final celebrated = ref.watch(_celebratedProvider);
  if (!celebrated.hasValue) return null;
  final latest = CicloSolar.latestAt(ref.watch(_levelProvider));
  if (latest == CicloSolar.fotosfera) return null;
  final seen = CicloSolar.byName(celebrated.value);
  return seen == null || seen.number < latest.number ? latest : null;
});

class CicloActions {
  CicloActions(this._ref);
  final Ref _ref;

  /// Shows [ciclo], if it's open.
  Future<void> choose(CicloSolar ciclo) async {
    if (!ciclo.isOpenAt(_ref.read(_levelProvider))) return;
    await _ref.read(prefsRepositoryProvider).set(_chosenKey, ciclo.name);
  }

  /// [ciclo]'s opening has been celebrated: it won't be again.
  Future<void> celebrated(CicloSolar ciclo) =>
      _ref.read(prefsRepositoryProvider).set(_celebratedKey, ciclo.name);
}

final cicloActionsProvider = Provider<CicloActions>(CicloActions.new);
