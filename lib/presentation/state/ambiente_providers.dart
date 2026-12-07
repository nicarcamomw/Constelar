import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ambiente/ambiente.dart';
import 'sky_providers.dart';

const _ambienteKey = 'ambiente';

/// The ambiente kept on the phone (null: never chosen). Public so the app
/// can read it before its first frame.
final storedAmbienteProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_ambienteKey),
);

/// The ambiente the app is in. Kept on the phone: Constelar opens where the
/// Controller left it.
final ambienteProvider = Provider<Ambiente>(
  (ref) => Ambiente.byName(ref.watch(storedAmbienteProvider).value),
);

/// Where the last switch was touched, in global coordinates: the new sky
/// opens from there. Null means from the top of the screen.
final ambienteRevealOrigin = ValueNotifier<Offset?>(null);

class AmbienteActions {
  AmbienteActions(this._ref);
  final Ref _ref;

  /// Moves to [to]; [from] is where the touch was, for the reveal.
  Future<void> switchTo(Ambiente to, {Offset? from}) async {
    if (to == _ref.read(ambienteProvider)) return;
    ambienteRevealOrigin.value = from;
    await _ref.read(prefsRepositoryProvider).set(_ambienteKey, to.name);
  }
}

final ambienteActionsProvider = Provider<AmbienteActions>(AmbienteActions.new);
